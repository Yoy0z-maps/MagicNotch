import AppKit
import AVFoundation
import ConvertCore
import Observation

/// 변환 한 건
@MainActor
@Observable
final class ConvertJob: Identifiable {
    enum State: Equatable {
        case waiting
        case running
        case done(URL)
        case failed(String)
    }

    let id = UUID()
    let input: URL
    let target: ConvertTarget
    var state: State = .waiting
    var progress: Double = 0

    var isFinished: Bool {
        switch state {
        case .done, .failed: true
        case .waiting, .running: false
        }
    }

    init(input: URL, target: ConvertTarget) {
        self.input = input
        self.target = target
    }
}

/// 변환 대기열: 한 번에 하나씩 바꾼다. 끝나면 파일 트레이에 담거나 Finder에서 보여 준다.
@MainActor
@Observable
final class ConvertService {
    let settings: ConvertSettings
    private(set) var jobs: [ConvertJob] = []
    private(set) var isWorking = false
    /// 마지막으로 넣을 때 한 번에 바꿀 수 있는 수를 넘어 뺀 파일 수 (창과 노치에서 알린다)
    private(set) var excluded = 0

    /// 한 묶음이 끝났을 때 (만든 파일들, 실패 수)
    @ObservationIgnored var onBatchFinished: (([URL], Int) -> Void)?
    @ObservationIgnored private var worker: Task<Void, Never>?
    @ObservationIgnored private var batchOutputs: [URL] = []
    @ObservationIgnored private var batchFailures = 0
    /// "매번 묻기"로 고른 폴더 (한 묶음 동안)
    @ObservationIgnored private var chosenFolder: URL?

    init(settings: ConvertSettings) {
        self.settings = settings
    }

    /// 사진·동영상을 바꾼다. `target`이 없으면 설정의 기본 형식(사진은 JPG, 동영상은 MP4)으로.
    /// 한 번에 `ConvertFormats.batchLimit`개까지. 넘는 파일은 빼고 `excluded`에 남긴다.
    /// 바꿀 수 없는 파일은 건너뛰고, 건너뛴 수(뺀 파일 포함)를 돌려준다.
    @discardableResult
    func convert(_ urls: [URL], to target: ConvertTarget? = nil) -> Int {
        var skipped = 0
        var added: [ConvertJob] = []
        for url in urls {
            guard let kind = ConvertFormats.kind(of: url) else { skipped += 1; continue }
            let chosen = target.flatMap { $0.kind == kind ? $0 : nil }
                ?? (kind == .image ? settings.imageTarget : settings.videoTarget)
            added.append(ConvertJob(input: url, target: chosen))
        }
        let pending = jobs.filter { $0.state == .waiting || $0.state == .running }.count
        let accepted = ConvertFormats.accepted(added.count, pending: pending)
        excluded = added.count - accepted
        skipped += excluded
        added = Array(added.prefix(accepted))
        guard !added.isEmpty else { return skipped }
        if settings.destination == .ask, !isWorking {
            let panel = NSOpenPanel()
            panel.canChooseDirectories = true
            panel.canChooseFiles = false
            panel.canCreateDirectories = true
            panel.prompt = L("여기에 저장")
            panel.message = L("변환한 파일을 저장할 폴더를 고르세요")
            NSApp.activate()
            guard panel.runModal() == .OK, let folder = panel.url else { return skipped }
            chosenFolder = folder
        }
        jobs.insert(contentsOf: added.reversed(), at: 0)
        // 목록이 길어지면 끝난 것만 오래된 순서로 지운다 (기다리는 파일을 지우면 말없이 빠진다)
        while jobs.count > 50, let index = jobs.lastIndex(where: \.isFinished) { jobs.remove(at: index) }
        startWorkerIfNeeded()
        return skipped
    }

    var excludedMessage: String {
        L("한 번에 \(ConvertFormats.batchLimit)개까지 변환할 수 있어 \(excluded)개는 뺐습니다")
    }

    func clearFinished() {
        jobs.removeAll(where: \.isFinished)
        excluded = 0
    }

    func cancelAll() {
        worker?.cancel()
        worker = nil
        for job in jobs where job.state == .waiting || job.state == .running {
            job.state = .failed(L("취소함"))
        }
        isWorking = false
    }

    private func startWorkerIfNeeded() {
        guard worker == nil else { return }
        isWorking = true
        batchOutputs = []
        batchFailures = 0
        worker = Task { [weak self] in
            while let self, !Task.isCancelled, let job = self.jobs.last(where: { $0.state == .waiting }) {
                await self.run(job)
            }
            guard let self else { return }
            self.worker = nil
            self.isWorking = false
            self.chosenFolder = nil
            if !Task.isCancelled { self.onBatchFinished?(self.batchOutputs, self.batchFailures) }
        }
    }

    private func run(_ job: ConvertJob) async {
        job.state = .running
        job.progress = 0
        let folder = outputFolder(for: job.input)
        let output = ConvertFormats.outputURL(for: job.input, target: job.target, in: folder)
        let options = currentOptions()
        let progress: @Sendable (Double) -> Void = { value in
            Task { @MainActor in job.progress = value }
        }
        let input = job.input
        let target = job.target
        do {
            switch target {
            case .jpg, .png:
                try await Task.detached(priority: .userInitiated) {
                    try ConvertEngine.convertImage(input, to: output, target: target, options: options)
                }.value
            case .mp4:
                try await ConvertEngine.convertVideoToMP4(input, to: output, options: options, progress: progress)
            case .gif:
                try await Task.detached(priority: .userInitiated) {
                    try await ConvertEngine.convertVideoToGIF(input, to: output, options: options, progress: progress)
                }.value
            }
            job.progress = 1
            job.state = .done(output)
            batchOutputs.append(output)
        } catch {
            job.state = .failed(error.localizedDescription)
            batchFailures += 1
        }
    }

    private func outputFolder(for input: URL) -> URL {
        switch settings.destination {
        case .beside:
            let folder = input.deletingLastPathComponent()
            // 쓸 수 없는 곳(읽기 전용 디스크 등)이면 다운로드 폴더로
            return FileManager.default.isWritableFile(atPath: folder.path) ? folder : downloads
        case .downloads: return downloads
        case .ask: return chosenFolder ?? downloads
        }
    }

    private var downloads: URL {
        FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first ?? URL(filePath: NSHomeDirectory())
    }

    private func currentOptions() -> ConvertOptions {
        var options = ConvertOptions()
        options.jpegQuality = settings.jpegQuality
        options.maxImageSize = settings.maxImageSize
        options.removeLocation = settings.removeLocation
        options.videoPreset = switch settings.videoResolution {
        case .original: AVAssetExportPresetHighestQuality
        case .fullHD: AVAssetExportPreset1920x1080
        case .hd: AVAssetExportPreset1280x720
        }
        options.gifFPS = settings.gifFPS
        options.gifWidth = settings.gifWidth
        return options
    }

    #if DEBUG
    /// 스토어 그림용 예시 목록 (실제 파일은 바꾸지 않는다)
    func debugShowSamples() {
        let samples: [(String, ConvertTarget, ConvertJob.State, Double)] = [
            ("IMG_2048.HEIC", .jpg, .done(URL(filePath: "/tmp/IMG_2048.jpg")), 1),
            ("IMG_2049.HEIC", .jpg, .done(URL(filePath: "/tmp/IMG_2049.jpg")), 1),
            ("Screen Recording.mov", .mp4, .running, 0.64),
            ("Cat jump.MOV", .gif, .waiting, 0),
        ]
        jobs = samples.map { name, target, state, progress in
            let job = ConvertJob(input: URL(filePath: "/tmp/\(name)"), target: target)
            job.state = state
            job.progress = progress
            return job
        }
        isWorking = true
    }
    #endif
}
