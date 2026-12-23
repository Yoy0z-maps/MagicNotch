import AVFoundation
import Observation
import Speech

/// 메모 받아쓰기: 말한 내용을 Mac 안에서 글로 바꿔 메모 입력칸에 넣는다 (macOS의 온디바이스 받아쓰기 모델).
/// 음성은 저장하거나 밖으로 보내지 않는다.
@MainActor
@Observable
final class MemoDictation {
    enum State: Equatable {
        case idle
        case preparing
        /// 이 언어의 받아쓰기 모델을 내려받는 중 (0...1)
        case downloading(Double)
        case listening
        case failed(String)
    }

    private(set) var state: State = .idle
    /// 아직 확정되지 않은 글 (회색으로 보인다)
    private(set) var partial = ""
    /// 마이크 소리 크기 0...1 (말하고 있는지 보여 주는 데만 쓴다)
    private(set) var level: Double = 0

    /// 확정된 글
    @ObservationIgnored var onText: ((String) -> Void)?
    @ObservationIgnored private var engine: AVAudioEngine?
    @ObservationIgnored private var analyzer: SpeechAnalyzer?
    @ObservationIgnored private var feeder: AudioFeeder?
    @ObservationIgnored private var resultsTask: Task<Void, Never>?
    @ObservationIgnored private var limitTask: Task<Void, Never>?
    @ObservationIgnored private var session = 0
    /// 저장했거나 취소해서 남은 결과를 버린다
    @ObservationIgnored private var dropResults = false
    /// 짧은 메모용: 이 시간이 지나면 저절로 멈춘다
    static let maxDuration: Duration = .seconds(120)

    var isActive: Bool {
        switch state {
        case .preparing, .downloading, .listening: true
        case .idle, .failed: false
        }
    }

    func toggle(localeID: String) {
        if isActive { stop() } else { Task { await start(localeID: localeID) } }
    }

    // MARK: 시작

    func start(localeID: String) async {
        guard !isActive else { return }
        session += 1
        let current = session
        state = .preparing
        partial = ""
        dropResults = false
        do {
            try await requestPermissions()
            guard let locale = await Self.resolveLocale(localeID) else {
                throw DictationError.message(L("이 언어는 받아쓰기를 지원하지 않습니다"))
            }
            let transcriber = DictationTranscriber(locale: locale, preset: .progressiveShortDictation)
            try await installModelIfNeeded(for: transcriber, session: current)
            guard current == session else { return }
            guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else {
                throw DictationError.message(L("받아쓰기를 시작하지 못했습니다"))
            }
            let analyzer = SpeechAnalyzer(modules: [transcriber])
            let (stream, builder) = AsyncStream<AnalyzerInput>.makeStream()
            try await analyzer.start(inputSequence: stream)
            guard current == session else {
                builder.finish()
                await analyzer.cancelAndFinishNow()
                return
            }
            self.analyzer = analyzer

            resultsTask = Task { [weak self] in
                do {
                    for try await result in transcriber.results {
                        let text = String(result.text.characters)
                        self?.receive(text, isFinal: result.isFinal)
                    }
                } catch {
                    self?.fail(error)
                }
            }

            let engine = AVAudioEngine()
            let input = engine.inputNode
            let inputFormat = input.outputFormat(forBus: 0)
            guard inputFormat.sampleRate > 0, let feeder = AudioFeeder(from: inputFormat, to: format, continuation: builder) else {
                throw DictationError.message(L("마이크를 찾지 못했습니다"))
            }
            feeder.onLevel = { [weak self] value in
                Task { @MainActor in self?.level = value }
            }
            input.installTap(onBus: 0, bufferSize: 2048, format: inputFormat) { buffer, _ in
                feeder.feed(buffer)
            }
            engine.prepare()
            try engine.start()
            self.engine = engine
            self.feeder = feeder
            state = .listening
            limitTask = Task { [weak self] in
                try? await Task.sleep(for: Self.maxDuration)
                guard !Task.isCancelled else { return }
                self?.stop()
            }
        } catch {
            guard current == session else { return }
            fail(error)
        }
    }

    /// 듣기를 멈추고, 남은 소리까지 글로 바꾼 뒤 끝낸다
    func stop() {
        session += 1
        limitTask?.cancel()
        limitTask = nil
        if let engine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
        }
        engine = nil
        feeder?.finish()
        feeder = nil
        level = 0
        if let analyzer {
            self.analyzer = nil
            let results = resultsTask
            resultsTask = nil
            Task { [weak self] in
                try? await analyzer.finalizeAndFinishThroughEndOfInput()
                await results?.value
                self?.flushPartial()
            }
        } else {
            resultsTask?.cancel()
            resultsTask = nil
        }
        if case .failed = state { return }
        state = .idle
    }

    /// 남은 결과를 버리고 멈춘다 (메모를 저장할 때: 확정되지 않은 글은 저장하는 쪽이 이미 가져갔다)
    func cancel() {
        dropResults = true
        partial = ""
        stop()
    }

    func dismissError() {
        if case .failed = state { state = .idle }
    }

    // MARK: 결과

    private func receive(_ text: String, isFinal: Bool) {
        guard !dropResults else { return }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if isFinal {
            partial = ""
            if !trimmed.isEmpty { onText?(trimmed) }
        } else {
            partial = trimmed
        }
    }

    /// 멈춘 뒤 확정되지 않고 남은 글도 버리지 않는다
    private func flushPartial() {
        guard !dropResults else { return }
        let rest = partial
        partial = ""
        if !rest.isEmpty { onText?(rest) }
    }

    private func fail(_ error: Error) {
        let message = (error as? DictationError)?.text ?? error.localizedDescription
        stop()
        state = .failed(message)
    }

    // MARK: 준비

    private func requestPermissions() async throws {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: break
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .audio) else { throw DictationError.microphoneDenied }
        default: throw DictationError.microphoneDenied
        }
        // 음성 인식 권한 (앱 Info.plist에 사용 목적이 있을 때만 묻는다: 없으면 macOS가 앱을 종료한다)
        guard Bundle.main.object(forInfoDictionaryKey: "NSSpeechRecognitionUsageDescription") != nil else { return }
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized: break
        case .notDetermined:
            let status = await withCheckedContinuation { continuation in
                SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
            }
            guard status == .authorized else { throw DictationError.speechDenied }
        default: throw DictationError.speechDenied
        }
    }

    private func installModelIfNeeded(for transcriber: DictationTranscriber, session current: Int) async throws {
        guard let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) else { return }
        state = .downloading(0)
        let progress = request.progress
        let watcher = Task { [weak self] in
            while !Task.isCancelled {
                if let self, current == self.session { self.state = .downloading(progress.fractionCompleted) }
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
        defer { watcher.cancel() }
        try await request.downloadAndInstall()
    }

    /// 고른 언어 ("" = Mac 언어 설정 순서대로 지원되는 첫 언어)
    static func resolveLocale(_ identifier: String) async -> Locale? {
        if !identifier.isEmpty {
            return await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: identifier))
        }
        for preferred in Locale.preferredLanguages {
            if let locale = await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: preferred)) {
                return locale
            }
        }
        return await DictationTranscriber.supportedLocale(equivalentTo: Locale.current)
    }

    /// 설정에서 고를 수 있는 언어 (앱이 지원하는 10개 언어 중 받아쓰기가 되는 것)
    static let choices = ["ko-KR", "en-US", "ja-JP", "zh-CN", "zh-TW", "es-ES", "fr-FR", "de-DE", "pt-BR", "ru-RU"]
}

private enum DictationError: Error {
    case microphoneDenied
    case speechDenied
    case message(String)

    var text: String {
        switch self {
        case .microphoneDenied: L("마이크 권한이 없습니다. 시스템 설정 → 개인정보 보호 및 보안 → 마이크에서 Magic Notch를 켜 주세요.")
        case .speechDenied: L("음성 인식 권한이 없습니다. 시스템 설정 → 개인정보 보호 및 보안 → 음성 인식에서 Magic Notch를 켜 주세요.")
        case .message(let text): text
        }
    }
}

/// 마이크 소리를 받아쓰기 모델이 원하는 형식으로 바꿔 넘긴다 (오디오 스레드에서 돈다)
private final class AudioFeeder: @unchecked Sendable {
    private let converter: AVAudioConverter
    private let outputFormat: AVAudioFormat
    private let continuation: AsyncStream<AnalyzerInput>.Continuation
    private let lock = NSLock()
    private var finished = false
    var onLevel: (@Sendable (Double) -> Void)?
    private var lastLevelReport = Date.distantPast

    init?(from input: AVAudioFormat, to output: AVAudioFormat, continuation: AsyncStream<AnalyzerInput>.Continuation) {
        guard let converter = AVAudioConverter(from: input, to: output) else { return nil }
        self.converter = converter
        outputFormat = output
        self.continuation = continuation
    }

    func feed(_ buffer: AVAudioPCMBuffer) {
        lock.lock()
        defer { lock.unlock() }
        guard !finished else { return }
        reportLevel(buffer)
        let ratio = outputFormat.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up)) + 16
        guard let output = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: capacity) else { return }
        var consumed = false
        var error: NSError?
        converter.convert(to: output, error: &error) { _, status in
            if consumed {
                status.pointee = .noDataNow
                return nil
            }
            consumed = true
            status.pointee = .haveData
            return buffer
        }
        guard error == nil, output.frameLength > 0 else { return }
        continuation.yield(AnalyzerInput(buffer: output))
    }

    func finish() {
        lock.lock()
        finished = true
        lock.unlock()
        continuation.finish()
    }

    private func reportLevel(_ buffer: AVAudioPCMBuffer) {
        let now = Date()
        guard now.timeIntervalSince(lastLevelReport) > 0.08, let channel = buffer.floatChannelData?[0] else { return }
        lastLevelReport = now
        let count = Int(buffer.frameLength)
        guard count > 0 else { return }
        var sum: Float = 0
        for index in 0..<count { sum += channel[index] * channel[index] }
        let rms = sqrt(sum / Float(count))
        // 대략 -50dB...0dB를 0...1로
        let decibels = 20 * log10(max(rms, 0.000_01))
        onLevel?(Double(min(1, max(0, (decibels + 50) / 50))))
    }
}
