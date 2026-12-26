import AppKit
@preconcurrency import AVFoundation
import Carbon.HIToolbox
@preconcurrency import ScreenCaptureKit
import SwiftUI

/// 화면 녹화: 영역 또는 화면 전체, 시스템 소리·마이크, 웹캠, 클릭·키 입력 표시
@MainActor
final class Recorder: NSObject {
    enum State: Equatable { case idle, countdown, recording, finishing }

    private(set) var state: State = .idle { didSet { onStateChange?() } }
    var onStateChange: (() -> Void)?
    var onError: ((String) -> Void)?
    /// 녹화를 마치면 파일(MP4, `CaptureFiles.recordingFolder` 안)과 녹화한 화면
    var onFinish: ((URL, NSScreen) -> Void)?

    private let settings: CaptureSettings
    private var stream: SCStream?
    private var recordingOutput: SCRecordingOutput?
    private var file: RecordingFile?
    private var finishTask: Task<Void, Never>?
    private var discarding = false
    private var screen: NSScreen?
    private var startDate: Date?
    private var statusItem: NSStatusItem?
    private var timer: Timer?
    private var cancelled = false
    private let sink = StreamSink()

    private var webcam: WebcamBubble?
    private var keys: KeystrokeOverlay?
    private var countdownWindow: NSWindow?

    init(settings: CaptureSettings) {
        self.settings = settings
    }

    var isActive: Bool { state != .idle }

    /// - Parameters:
    ///   - rect: 화면 안 좌표(왼쪽 위 원점, 점). `nil`이면 화면 전체
    func start(on screen: NSScreen, display: SCDisplay, rect: CGRect?) {
        guard state == .idle else { return }
        self.screen = screen
        cancelled = false
        discarding = false
        let area = (rect ?? CGRect(origin: .zero, size: screen.frame.size)).integral
        Task {
            if settings.recordMicrophone, !(await Self.requestAccess(.audio)) {
                onError?(L("마이크 권한이 없어 마이크 소리는 빼고 녹화합니다"))
            }
            if settings.recordWebcam {
                if await Self.requestAccess(.video) {
                    webcam = WebcamBubble(screen: screen, area: area)
                } else {
                    onError?(L("카메라 권한이 없어 웹캠 없이 녹화합니다"))
                }
            }
            if settings.showKeystrokes, AXIsProcessTrusted() {
                keys = KeystrokeOverlay(screen: screen, area: area)
            }
            if settings.countdown {
                state = .countdown
                await runCountdown(on: screen, area: area)
                if cancelled { return cleanUp() }
            }
            await begin(display: display, area: area, screen: screen)
        }
    }

    private static func requestAccess(_ type: AVMediaType) async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: type) {
        case .authorized: true
        case .notDetermined: await AVCaptureDevice.requestAccess(for: type)
        default: false
        }
    }

    private func begin(display: SCDisplay, area: CGRect, screen: NSScreen) async {
        do {
            let content = try await ScreenGrabber.shareableContent()
            let pid = ProcessInfo.processInfo.processIdentifier
            guard let current = content.displays.first(where: { $0.displayID == display.displayID }) else { throw ScreenGrabber.GrabError.noDisplay }
            // 이 앱의 창은 빼되, 웹캠·키 입력 표시는 녹화에 넣는다
            let shown = Set([webcam?.windowNumber, keys?.windowNumber].compactMap { $0 })
            let exceptions = content.windows.filter { shown.contains(Int($0.windowID)) }
            let filter = SCContentFilter(display: current, excludingApplications: content.applications.filter { $0.processID == pid },
                                         exceptingWindows: exceptions)

            let scale = screen.backingScaleFactor
            let config = SCStreamConfiguration()
            let fullScreen = area.size == screen.frame.size
            if !fullScreen { config.sourceRect = area }
            config.width = Self.even(area.width * scale)
            config.height = Self.even(area.height * scale)
            config.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(max(10, settings.recordingFPS)))
            config.pixelFormat = kCVPixelFormatType_32BGRA
            config.showsCursor = settings.showCursor
            config.showMouseClicks = settings.showClicks
            config.queueDepth = 6
            config.capturesAudio = settings.recordSystemAudio
            config.excludesCurrentProcessAudio = true
            config.sampleRate = 48_000
            config.channelCount = 2
            config.captureMicrophone = settings.recordMicrophone && AVCaptureDevice.authorizationStatus(for: .audio) == .authorized

            let url = CaptureFiles.uniqueURL(in: CaptureFiles.recordingFolder, name: CaptureFiles.recordingName(ext: "mp4"))
            let outputConfig = SCRecordingOutputConfiguration()
            outputConfig.outputURL = url
            outputConfig.outputFileType = .mp4
            outputConfig.videoCodecType = .h264
            if #available(macOS 27.0, *) {
                outputConfig.mixesAudioWithMicrophone = true
            }
            let file = RecordingFile(url: url) { [weak self] in
                Task { @MainActor in self?.onError?(L("녹화 파일을 쓰지 못했습니다")) }
            }
            let output = SCRecordingOutput(configuration: outputConfig, delegate: file)

            let stream = SCStream(filter: filter, configuration: config, delegate: self)
            // 녹화 출력만 있어도 되지만, 받는 곳이 없다는 기록이 쌓이지 않도록 빈 출력을 단다
            try stream.addStreamOutput(sink, type: .screen, sampleHandlerQueue: sink.queue)
            if config.capturesAudio { try stream.addStreamOutput(sink, type: .audio, sampleHandlerQueue: sink.queue) }
            if config.captureMicrophone { try stream.addStreamOutput(sink, type: .microphone, sampleHandlerQueue: sink.queue) }
            try stream.addRecordingOutput(output)
            try await stream.startCapture()
            if cancelled {
                // 준비하는 동안 플러그인을 껐다
                try? await stream.stopCapture()
                try? FileManager.default.removeItem(at: url)
                return cleanUp()
            }

            self.stream = stream
            recordingOutput = output
            self.file = file
            startDate = Date()
            state = .recording
            showStatusItem()
        } catch {
            onError?(ScreenGrabber.hasPermission ? L("녹화를 시작하지 못했습니다") : L("화면 기록 권한이 필요합니다"))
            cleanUp()
        }
    }

    private static func even(_ value: CGFloat) -> Int {
        let v = Int(value.rounded())
        return v - v % 2
    }

    /// 녹화를 마치고 파일을 넘긴다
    func stop() {
        switch state {
        case .countdown:
            cancel()
        case .recording:
            beginFinishing(keep: true)
        default:
            break
        }
    }

    /// 플러그인을 끄거나 앱을 끝낼 때: 준비 중이면 그만두고, 녹화 중이면 여기까지를 파일로 마무리한다.
    /// 마무리할 것이 있으면 끝날 때까지 기다릴 수 있는 작업을 돌려준다.
    @discardableResult
    func shutDown() -> Task<Void, Never>? {
        cancelled = true
        if state == .countdown { cancel() }
        if state == .recording { beginFinishing(keep: true) }
        return finishTask
    }

    /// 앱이 끝나기 직전에 메인 스레드에서 기다린다. 파일이 마무리되었거나 마무리할 것이 없으면 true
    func waitForFile(timeout: TimeInterval) -> Bool {
        guard let file else { return true }
        let done = file.wait(timeout: timeout)
        if discarding { try? FileManager.default.removeItem(at: file.url) }
        return done
    }

    /// 녹화를 버린다
    func cancel() {
        switch state {
        case .countdown:
            cancelled = true
            countdownWindow?.orderOut(nil)
        case .recording:
            beginFinishing(keep: false)
        default:
            break
        }
    }

    private func beginFinishing(keep: Bool) {
        guard let stream, let file else { return }
        state = .finishing
        discarding = !keep
        // 앱을 끝낼 때는 메인 스레드가 기다리고 있으므로 다른 스레드에서 멈춘다
        Task.detached {
            try? await stream.stopCapture()
            // 녹화 출력이 끝났다고 알리지 않아도 5초 뒤에는 넘어간다
            try? await Task.sleep(for: .seconds(5))
            file.complete(false)
        }
        finishTask = Task {
            let finished = await file.result()
            finish(file.url, finished: finished, keep: keep)
            finishTask = nil
        }
    }

    private func finish(_ url: URL, finished: Bool, keep: Bool) {
        let screen = screen
        cleanUp()
        if keep, finished || FileManager.default.fileExists(atPath: url.path), let screen {
            onFinish?(url, screen)
        } else {
            try? FileManager.default.removeItem(at: url)
        }
    }

    private func cleanUp() {
        stream = nil
        recordingOutput = nil
        file = nil
        timer?.invalidate()
        timer = nil
        if let statusItem { NSStatusBar.system.removeStatusItem(statusItem) }
        statusItem = nil
        webcam?.close()
        webcam = nil
        keys?.close()
        keys = nil
        countdownWindow?.orderOut(nil)
        countdownWindow = nil
        state = .idle
    }

    // MARK: 메뉴 막대 표시

    private func showStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(statusClicked)
        item.button?.toolTip = L("클릭하면 녹화를 마칩니다")
        statusItem = item
        updateStatus()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateStatus() }
        }
    }

    private func updateStatus() {
        guard let button = statusItem?.button, let startDate else { return }
        let seconds = Int(Date().timeIntervalSince(startDate))
        let title = String(format: " %d:%02d", seconds / 60, seconds % 60)
        button.image = NSImage(systemSymbolName: "stop.circle.fill", accessibilityDescription: L("녹화 마치기"))
        button.contentTintColor = .systemRed
        button.attributedTitle = NSAttributedString(string: title, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: NSColor.systemRed,
        ])
        button.imagePosition = .imageLeading
    }

    @objc private func statusClicked() {
        if NSApp.currentEvent?.modifierFlags.contains(.option) == true {
            cancel()
        } else {
            stop()
        }
    }

    // MARK: 카운트다운

    private func runCountdown(on screen: NSScreen, area: CGRect) async {
        let size = NSSize(width: 150, height: 150)
        let frame = screen.frame
        let origin = NSPoint(x: frame.minX + area.midX - size.width / 2, y: frame.maxY - area.midY - size.height / 2)
        let window = NSPanel(contentRect: NSRect(origin: origin, size: size), styleMask: [.borderless, .nonactivatingPanel],
                             backing: .buffered, defer: false)
        window.level = .screenSaver
        window.isOpaque = false
        window.backgroundColor = .clear
        window.ignoresMouseEvents = true
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let model = CountdownModel()
        window.contentView = NSHostingView(rootView: CountdownView(model: model))
        window.orderFrontRegardless()
        countdownWindow = window
        for n in stride(from: 3, through: 1, by: -1) {
            model.value = n
            try? await Task.sleep(for: .seconds(1))
            if cancelled { break }
        }
        window.orderOut(nil)
        countdownWindow = nil
    }
}

extension Recorder: SCStreamDelegate {
    nonisolated func stream(_ stream: SCStream, didStopWithError error: any Error) {
        Task { @MainActor in
            guard self.state == .recording else { return }
            self.beginFinishing(keep: true)
        }
    }
}

/// 녹화 파일 하나가 다 쓰였는지. 메인 스레드가 막혀 있어도(앱 종료 중) 알 수 있게 메인 액터 밖에서 받는다.
final class RecordingFile: NSObject, SCRecordingOutputDelegate, @unchecked Sendable {
    let url: URL
    private let onFailure: @Sendable () -> Void
    private let group = DispatchGroup()
    private let lock = NSLock()
    private var finished: Bool?

    init(url: URL, onFailure: @escaping @Sendable () -> Void) {
        self.url = url
        self.onFailure = onFailure
        group.enter()
    }

    /// 처음 알린 결과만 쓴다
    func complete(_ value: Bool) {
        lock.lock(); defer { lock.unlock() }
        guard finished == nil else { return }
        finished = value
        group.leave()
    }

    func wait(timeout: TimeInterval) -> Bool {
        group.wait(timeout: .now() + timeout) == .success
    }

    func result() async -> Bool {
        await withCheckedContinuation { continuation in
            group.notify(queue: .global()) { [self] in
                continuation.resume(returning: lock.withLock { finished ?? false })
            }
        }
    }

    func recordingOutputDidFinishRecording(_ recordingOutput: SCRecordingOutput) { complete(true) }

    func recordingOutput(_ recordingOutput: SCRecordingOutput, didFailWithError error: any Error) {
        onFailure()
        complete(false)
    }
}

/// 받은 장면을 버리는 출력
private final class StreamSink: NSObject, SCStreamOutput, @unchecked Sendable {
    let queue = DispatchQueue(label: "app.magicnotch.plugin.capture.sink", qos: .utility)
    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {}
}

@MainActor
@Observable
private final class CountdownModel {
    var value = 3
}

private struct CountdownView: View {
    let model: CountdownModel

    var body: some View {
        Text(verbatim: "\(model.value)")
            .font(.system(size: 72, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .contentTransition(.numericText(countsDown: true))
            .frame(width: 150, height: 150)
            .background(.black.opacity(0.6), in: Circle())
            .animation(.snappy, value: model.value)
    }
}

// MARK: 웹캠

/// 녹화 영역 오른쪽 아래의 둥근 웹캠 화면 (끌어서 옮길 수 있다)
@MainActor
final class WebcamBubble {
    private let window: NSPanel
    private let session = AVCaptureSession()

    var windowNumber: Int { window.windowNumber }

    init(screen: NSScreen, area: CGRect) {
        let side: CGFloat = min(200, max(120, area.width * 0.18))
        let frame = screen.frame
        let origin = NSPoint(x: frame.minX + area.maxX - side - 24, y: frame.maxY - area.maxY + 24)
        window = NSPanel(contentRect: NSRect(origin: origin, size: NSSize(width: side, height: side)),
                         styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.level = .statusBar
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.isMovableByWindowBackground = true
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let view = NSView(frame: NSRect(origin: .zero, size: NSSize(width: side, height: side)))
        view.wantsLayer = true
        view.layer?.cornerRadius = side / 2
        view.layer?.masksToBounds = true
        view.layer?.borderWidth = 3
        view.layer?.borderColor = NSColor.white.withAlphaComponent(0.9).cgColor
        view.layer?.backgroundColor = NSColor.black.cgColor
        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        preview.frame = view.bounds
        // 거울처럼 보이게
        preview.connection?.automaticallyAdjustsVideoMirroring = false
        preview.connection?.isVideoMirrored = true
        view.layer?.addSublayer(preview)
        window.contentView = view

        if let device = AVCaptureDevice.default(for: .video), let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input) {
            session.beginConfiguration()
            session.sessionPreset = .medium
            session.addInput(input)
            session.commitConfiguration()
            let session = session
            DispatchQueue.global(qos: .userInitiated).async { session.startRunning() }
        }
        window.orderFrontRegardless()
    }

    func close() {
        let session = session
        DispatchQueue.global(qos: .utility).async { session.stopRunning() }
        window.orderOut(nil)
    }
}

// MARK: 키 입력 표시

/// 누른 키를 녹화 영역 아래쪽에 잠깐 보여 준다 (손쉬운 사용 권한 필요)
@MainActor
final class KeystrokeOverlay {
    private let window: NSPanel
    private let model = KeystrokeModel()
    private var monitor: Any?
    private var flagsMonitor: Any?
    private var clearTask: Task<Void, Never>?

    var windowNumber: Int { window.windowNumber }

    init(screen: NSScreen, area: CGRect) {
        let size = NSSize(width: min(area.width - 40, 520), height: 64)
        let frame = screen.frame
        let origin = NSPoint(x: frame.minX + area.midX - size.width / 2, y: frame.maxY - area.maxY + 36)
        window = NSPanel(contentRect: NSRect(origin: origin, size: size), styleMask: [.borderless, .nonactivatingPanel],
                         backing: .buffered, defer: false)
        window.level = .statusBar
        window.isOpaque = false
        window.backgroundColor = .clear
        window.ignoresMouseEvents = true
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.contentView = NSHostingView(rootView: KeystrokeView(model: model))
        window.orderFrontRegardless()
        monitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let text = Self.describe(event)
            MainActor.assumeIsolated { self?.show(text) }
        }
    }

    private func show(_ text: String) {
        model.keys.append(text)
        if model.keys.count > 6 { model.keys.removeFirst(model.keys.count - 6) }
        clearTask?.cancel()
        clearTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.4))
            guard !Task.isCancelled else { return }
            self?.model.keys = []
        }
    }

    func close() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        clearTask?.cancel()
        window.orderOut(nil)
    }

    nonisolated static func describe(_ event: NSEvent) -> String {
        var text = ""
        let flags = event.modifierFlags
        if flags.contains(.control) { text += "⌃" }
        if flags.contains(.option) { text += "⌥" }
        if flags.contains(.shift) { text += "⇧" }
        if flags.contains(.command) { text += "⌘" }
        let special: [Int: String] = [
            kVK_Return: "↩", kVK_Tab: "⇥", kVK_Space: "␣", kVK_Delete: "⌫", kVK_Escape: "esc", kVK_ForwardDelete: "⌦",
            kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
            kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        ]
        if let symbol = special[Int(event.keyCode)] {
            text += symbol
        } else if let chars = event.charactersIgnoringModifiers, !chars.isEmpty {
            text += flags.intersection([.command, .control, .option]).isEmpty ? chars : chars.uppercased()
        }
        return text
    }
}

@MainActor
@Observable
private final class KeystrokeModel {
    var keys: [String] = []
}

private struct KeystrokeView: View {
    let model: KeystrokeModel

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Array(model.keys.enumerated()), id: \.offset) { _, key in
                Text(verbatim: key)
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.snappy(duration: 0.15), value: model.keys)
    }
}
