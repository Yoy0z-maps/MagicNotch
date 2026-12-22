import AppKit
import ImageIO

/// 시스템 '지금 재생 중'(MediaRemote)을 읽는 도우미 프로세스.
///
/// macOS 15.4부터 일반 앱은 MediaRemote를 읽을 수 없다. Apple이 서명한 /usr/bin/perl 안에서는
/// 아직 읽을 수 있어서, perl로 앱 번들의 libMagicNotchMediaRemote.dylib를 불러 실행한다
/// (소스: Helpers/MediaRemote/MediaRemoteBridge.m). 덕분에 Music·Spotify뿐 아니라
/// 브라우저(YouTube 등)처럼 macOS의 '지금 재생 중'에 나오는 앱이 모두 노치에 나온다.
///
/// 도우미는 재생 정보가 바뀔 때마다 표준 출력으로 JSON 한 줄을 보내고, 표준 입력으로 재생 명령을 받는다.
/// 앱이 끝나면 표준 입력이 닫혀 도우미도 함께 끝난다.
final class NowPlayingBridge: @unchecked Sendable {
    struct Update: Sendable {
        /// 재생 중인 앱. 브라우저 탭처럼 다른 프로세스가 대신 알리면 그 부모 앱
        var bundleID: String
        var title: String
        var artist: String
        var album: String
        var duration: Double?
        var elapsed: Double?
        var rate: Double
        var timestamp: Date
        var isPlaying: Bool
        /// 표지를 구분하는 값. 비어 있으면 표지가 없다
        var artworkID: String
        /// 표지가 바뀌었을 때만 들어 있다 (작게 줄인 것)
        var artwork: CGImage?
    }

    enum Event: Sendable {
        case ready
        case update(Update)
        case empty
        /// 이 Mac에서는 MediaRemote를 쓸 수 없다 (도우미가 스스로 알림)
        case unavailable
        /// 도우미가 끝났다 (종료 코드)
        case exited(Int32)
    }

    /// 표지를 이 크기(픽셀)까지 줄여 메모리를 아낀다
    private static let artworkPixels = 320

    private let queue = DispatchQueue(label: "app.magicnotch.nowplaying-bridge")
    private var process: Process?
    private var input: FileHandle?
    private var buffer = Data()
    private let onEvent: @MainActor @Sendable (Event) -> Void

    init(onEvent: @escaping @MainActor @Sendable (Event) -> Void) {
        self.onEvent = onEvent
    }

    static var libraryURL: URL? {
        guard let url = Bundle.main.privateFrameworksURL?.appendingPathComponent("libMagicNotchMediaRemote.dylib"),
              FileManager.default.fileExists(atPath: url.path) else { return nil }
        return url
    }

    /// 도우미를 실행할 수 있는지 (perl과 라이브러리가 있는지)
    static var isSupported: Bool {
        FileManager.default.isExecutableFile(atPath: "/usr/bin/perl") && libraryURL != nil
    }

    var isRunning: Bool { queue.sync { process?.isRunning ?? false } }

    func start() {
        queue.sync {
            guard process == nil, let library = Self.libraryURL else { return }
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
            // 라이브러리를 불러 mn_bridge_run을 실행한다. 돌아오지 않는다.
            process.arguments = [
                "-e",
                #"use DynaLoader; my $l = DynaLoader::dl_load_file($ARGV[0], 0) or die DynaLoader::dl_error(); "#
                    + #"my $s = DynaLoader::dl_find_symbol($l, "mn_bridge_run") or die "symbol"; "#
                    + #"&{DynaLoader::dl_install_xsub("main::mn_bridge_run", $s)}();"#,
                library.path,
            ]
            // 사용자 환경의 PERL5LIB·PERL5OPT 등이 끼어들지 않게 최소 환경으로 실행한다
            process.environment = ["PATH": "/usr/bin:/bin", "LANG": "en_US.UTF-8"]
            let output = Pipe(), input = Pipe()
            process.standardOutput = output
            process.standardInput = input
            process.standardError = FileHandle.nullDevice
            output.fileHandleForReading.readabilityHandler = { [weak self] handle in
                let data = handle.availableData
                guard let self else { return }
                if data.isEmpty {
                    handle.readabilityHandler = nil
                    return
                }
                self.queue.async { self.consume(data) }
            }
            process.terminationHandler = { [weak self] finished in
                guard let self else { return }
                let status = finished.terminationStatus
                self.queue.async {
                    guard self.process === finished else { return }
                    self.process = nil
                    self.input = nil
                    self.buffer.removeAll()
                    self.deliver(.exited(status))
                }
            }
            do {
                try process.run()
                self.process = process
                self.input = input.fileHandleForWriting
            } catch {
                NSLog("Magic Notch: now playing helper failed to start: \(error.localizedDescription)")
                deliver(.exited(-1))
            }
        }
    }

    func stop() {
        queue.sync {
            guard let process else { return }
            self.process = nil
            try? input?.close()
            input = nil
            buffer.removeAll()
            if process.isRunning { process.terminate() }
        }
    }

    /// play | pause | toggle | next | previous | seek <초>
    func send(_ command: String) {
        queue.async {
            guard let input = self.input, let data = (command + "\n").data(using: .utf8) else { return }
            try? input.write(contentsOf: data)
        }
    }

    // MARK: 출력 읽기 (queue 위에서)

    private func consume(_ data: Data) {
        buffer.append(data)
        while let newline = buffer.firstIndex(of: 0x0A) {
            let line = buffer.subdata(in: buffer.startIndex..<newline)
            buffer.removeSubrange(buffer.startIndex...newline)
            if let event = Self.parse(line) { deliver(event) }
        }
        // 한 줄이 비정상적으로 길면(표지 포함 몇 MB 이상) 버린다
        if buffer.count > 16 * 1024 * 1024 { buffer.removeAll() }
    }

    private func deliver(_ event: Event) {
        let onEvent = self.onEvent
        DispatchQueue.main.async { MainActor.assumeIsolated { onEvent(event) } }
    }

    static func parse(_ line: Data) -> Event? {
        guard let object = try? JSONSerialization.jsonObject(with: line) as? [String: Any] else { return nil }
        if object["ready"] as? Bool == true { return .ready }
        if object["error"] != nil { return .unavailable }
        if object["empty"] as? Bool == true { return .empty }
        guard let title = object["title"] as? String, !title.isEmpty else { return .empty }
        let bundle = object["bundle"] as? String ?? ""
        let parent = object["parent"] as? String ?? ""
        let rate = (object["rate"] as? NSNumber)?.doubleValue ?? 0
        var artwork: CGImage?
        if let base64 = object["artwork"] as? String, let data = Data(base64Encoded: base64) {
            artwork = thumbnail(data)
        }
        return .update(Update(
            bundleID: parent.isEmpty ? bundle : parent,
            title: title,
            artist: object["artist"] as? String ?? "",
            album: object["album"] as? String ?? "",
            duration: (object["duration"] as? NSNumber)?.doubleValue,
            elapsed: (object["elapsed"] as? NSNumber)?.doubleValue,
            rate: rate,
            timestamp: (object["timestamp"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue) } ?? Date(),
            isPlaying: (object["playing"] as? Bool ?? false) || rate > 0,
            artworkID: object["artworkID"] as? String ?? "",
            artwork: artwork
        ))
    }

    private static func thumbnail(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: artworkPixels,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
