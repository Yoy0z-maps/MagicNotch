import AppKit
import Darwin
import MagicNotchCore

/// macOS 스크린샷(⌘⇧3·⌘⇧4·⌘⇧5)을 클립보드 기록에 넣는다 (설정에서 켰을 때만).
/// macOS는 스크린샷을 파일로만 저장하고 클립보드는 건드리지 않아서, 저장 폴더를 지켜보다 새 스크린샷 파일을 가져온다.
/// 스크린샷인지는 macOS가 파일에 붙이는 표시(kMDItemIsScreenCapture)로 가린다. 다른 파일은 열지 않는다.
@MainActor
final class ScreenshotImporter {
    /// 새 스크린샷 파일
    var onScreenshot: ((URL) -> Void)?
    /// 저장 폴더를 읽지 못했다 (데스크탑 폴더 접근을 허용하지 않음 등)
    private(set) var problem: String?

    private var source: DispatchSourceFileSystemObject?
    private var folder: URL?
    private var known: Set<String> = []
    private var scanWork: DispatchWorkItem?

    static let imageExtensions: Set<String> = ["png", "jpg", "jpeg", "heic", "tiff", "tif", "gif"]

    /// 스크린샷 저장 폴더 (스크린샷 앱 → 옵션에서 바꾼 곳, 기본은 데스크탑)
    static var screenshotFolder: URL {
        if let raw = UserDefaults(suiteName: "com.apple.screencapture")?.string(forKey: "location"), !raw.isEmpty {
            let url = URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
            var isDirectory: ObjCBool = false
            if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue { return url }
        }
        return FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
    }

    var isRunning: Bool { source != nil }

    /// - Parameter folder: 지켜볼 폴더. 없으면 macOS 스크린샷 저장 폴더 (개발용 점검은 임시 폴더를 넘긴다)
    func start(folder: URL? = nil) {
        stop()
        let folder = folder ?? Self.screenshotFolder
        // 폴더 목록을 먼저 읽는다: 이미 있던 파일은 가져오지 않는다 (처음이면 macOS가 폴더 접근을 물어본다)
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else {
            problem = String(localized: "스크린샷 저장 폴더를 읽을 수 없습니다. 시스템 설정 → 개인정보 보호 및 보안 → 파일 및 폴더에서 Magic Notch를 허용해 주세요.")
            return
        }
        let descriptor = open(folder.path, O_EVTONLY)
        guard descriptor >= 0 else {
            problem = String(localized: "스크린샷 저장 폴더를 읽을 수 없습니다. 시스템 설정 → 개인정보 보호 및 보안 → 파일 및 폴더에서 Magic Notch를 허용해 주세요.")
            return
        }
        problem = nil
        self.folder = folder
        known = Set(names)
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: [.write], queue: .main)
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated { self?.scheduleScan() }
        }
        source.setCancelHandler { close(descriptor) }
        source.resume()
        self.source = source
    }

    func stop() {
        scanWork?.cancel()
        scanWork = nil
        source?.cancel()
        source = nil
        folder = nil
        known = []
    }

    /// 폴더가 바뀌면 잠시 모아서 한 번에 본다 (macOS는 임시 이름으로 썼다가 이름을 바꾼다)
    private func scheduleScan() {
        scanWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.scan() }
        }
        scanWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    private func scan() {
        guard let folder, let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else { return }
        let added = names.filter { !known.contains($0) }
        known = Set(names)
        for name in added.sorted() where !name.hasPrefix(".") {
            let url = folder.appending(path: name)
            guard Self.imageExtensions.contains(url.pathExtension.lowercased()), Self.isScreenshot(url) else { continue }
            onScreenshot?(url)
        }
    }

    /// macOS가 스크린샷 파일에 붙이는 표시가 있는지 (파일 내용은 읽지 않는다)
    nonisolated static func isScreenshot(_ url: URL) -> Bool {
        getxattr(url.path, "com.apple.metadata:kMDItemIsScreenCapture", nil, 0, 0, 0) > 0
    }
}

#if DEBUG
extension ClipboardService {
    /// MagicNotch --clipboard-check : 스크린샷 가져오기와 캡처 이미지 기록을 임시 폴더·임시 기록에서 확인한다.
    /// 실제 클립보드, 클립보드 기록, 키체인, 데스크탑은 건드리지 않는다.
    static func runScreenshotCheck() async -> Int32 {
        let fm = FileManager.default
        let sandbox = fm.temporaryDirectory.appending(path: "magicnotch-clipboard-check-\(UUID().uuidString)", directoryHint: .isDirectory)
        let watched = sandbox.appending(path: "Screenshots", directoryHint: .isDirectory)
        try? fm.createDirectory(at: watched, withIntermediateDirectories: true)
        let suite = "app.magicnotch.clipboardcheck"
        let defaults = UserDefaults(suiteName: suite)!
        defer {
            try? fm.removeItem(at: sandbox)
            defaults.removePersistentDomain(forName: suite)
        }
        var failures = 0
        func check(_ ok: Bool, _ label: String) {
            print(ok ? "  ✓ \(label)" : "  ✗ \(label)")
            if !ok { failures += 1 }
        }
        func pngData() -> Data {
            let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 40, pixelsHigh: 30, bitsPerSample: 8,
                                       samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                       colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            return rep.representation(using: .png, properties: [:])!
        }
        func write(_ name: String, screenshot: Bool) -> URL {
            let url = watched.appending(path: name)
            try? pngData().write(to: url)
            if screenshot {
                var one: UInt8 = 1
                _ = setxattr(url.path, "com.apple.metadata:kMDItemIsScreenCapture", &one, 1, 0, 0)
            }
            return url
        }

        // 1) 폴더 지켜보기: 스크린샷 표시가 있는 새 이미지만
        let importer = ScreenshotImporter()
        var seen: [String] = []
        importer.onScreenshot = { seen.append($0.lastPathComponent) }
        _ = write("before.png", screenshot: true)   // 켜기 전에 있던 파일은 가져오지 않는다
        importer.start(folder: watched)
        check(importer.isRunning && importer.problem == nil, "임시 폴더 지켜보기 시작")
        _ = write("shot.png", screenshot: true)
        _ = write("photo.png", screenshot: false)
        _ = write(".hidden.png", screenshot: true)
        try? "x".write(to: watched.appending(path: "notes.txt"), atomically: true, encoding: .utf8)
        try? await Task.sleep(for: .seconds(1.5))
        check(seen == ["shot.png"], "새 스크린샷만 감지 (\(seen))")
        importer.stop()
        _ = write("after.png", screenshot: true)
        try? await Task.sleep(for: .seconds(1))
        check(seen == ["shot.png"], "끈 뒤에는 감지하지 않음")

        // 2) 기록에 넣기: 이미지 항목, 출처는 스크린샷 앱
        let settings = AppSettings(defaults: defaults)
        let service = ClipboardService(settings: settings, keyProvider: InMemoryKeyProvider(), directory: sandbox)
        service.openRepository()
        service.importScreenshot(at: watched.appending(path: "shot.png"))
        try? await Task.sleep(for: .seconds(1))
        let item = service.items.first
        check(item?.kind == .image && item?.sourceBundleID == screenshotSourceBundleID,
              "기록에 이미지로 들어감 (출처: \(item?.sourceAppName ?? "없음"))")
        service.setPaused(true)
        service.importScreenshot(at: watched.appending(path: "after.png"))
        try? await Task.sleep(for: .seconds(1))
        check(service.items.count == 1, "일시 정지 중에는 넣지 않음")

        // 3) 캡처 플러그인이 클립보드에 쓰는 모양(NSImage + PNG)도 이미지 항목으로 읽히는지 (개인 판에서)
        let pasteboard = NSPasteboard.withUniqueName()
        pasteboard.clearContents()
        pasteboard.writeObjects([NSImage(data: pngData())!])
        pasteboard.setData(pngData(), forType: .png)
        let snapshot = PasteboardIO.read(pasteboard)
        let decision = settings.captureFilter.decision(types: (pasteboard.types ?? []).map(\.rawValue), sourceBundleID: "com.apple.Safari",
                                                       text: snapshot?.text, byteSize: snapshot?.byteSize ?? 0)
        pasteboard.releaseGlobally()
        check(snapshot?.kind == .image && decision == .accept, "캡처 플러그인의 복사도 이미지 항목으로 기록")
        service.flush()
        print(failures == 0 ? "모두 통과" : "실패 \(failures)개")
        return failures == 0 ? 0 : 1
    }
}
#endif

