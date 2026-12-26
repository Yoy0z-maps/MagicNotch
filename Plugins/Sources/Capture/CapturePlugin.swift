import AppKit
@preconcurrency import AVFoundation
import Carbon.HIToolbox
import MagicNotchKit
@preconcurrency import ScreenCaptureKit
import SwiftUI
import Vision

/// 캡처 플러그인 (CleanShot 방식): 영역·창·전체 화면·스크롤 캡처, 고정, 주석, 녹화, 글자 인식, 색상 추출
@objc(CapturePlugin)
final class CapturePlugin: NSObject, MagicNotchPlugin {
    enum Action: String, CaseIterable {
        case fullScreen, area, window, scrolling, record, text, color

        var title: String {
            switch self {
            case .fullScreen: L("전체 화면 캡처")
            case .area: L("영역 캡처")
            case .window: L("창 캡처")
            case .scrolling: L("스크롤 캡처")
            case .record: L("화면 녹화")
            case .text: L("글자 인식 (OCR)")
            case .color: L("색상 추출")
            }
        }

        var symbol: String {
            switch self {
            case .fullScreen: "macwindow.on.rectangle"
            case .area: "viewfinder"
            case .window: "macwindow"
            case .scrolling: "arrow.down.doc"
            case .record: "record.circle"
            case .text: "text.viewfinder"
            case .color: "eyedropper"
            }
        }

        /// ⌥⇧ + 숫자
        var keyCode: Int {
            switch self {
            case .fullScreen: kVK_ANSI_3
            case .area: kVK_ANSI_4
            case .window: kVK_ANSI_5
            case .scrolling: kVK_ANSI_6
            case .record: kVK_ANSI_7
            case .text: kVK_ANSI_8
            case .color: kVK_ANSI_9
            }
        }

        /// 설정 → 단축키에서 쓰는 ID
        var shortcutID: String { "capture.\(rawValue)" }
        /// 처음 단축키: ⌥⇧ + 숫자
        var defaultCombo: KeyCombo { KeyCombo(keyCode: keyCode, modifiers: optionKey | shiftKey) }
    }

    private let host: any PluginHost
    let settings = CaptureSettings()
    private let output: CaptureOutput
    private let recorder: Recorder
    /// 앱에 맡긴 단축키 (설정 → 단축키에서 바꾼다)
    let shortcuts: PluginShortcuts
    private var overlay: SelectionOverlay?
    private var scrollSession: ScrollCaptureSession?
    private var busy = false
    private var isStarted = false
    /// 마친 녹화를 GIF로 바꾸거나 넘기는 중인 수
    private var delivering = 0
    private var terminationObserver: (any NSObjectProtocol)?

    init(host: any PluginHost) {
        self.host = host
        output = CaptureOutput(settings: settings, host: host)
        recorder = Recorder(settings: settings)
        shortcuts = PluginShortcuts(host: host)
        super.init()
        settings.onShortcutsChange = { [weak self] in self?.registerShortcuts() }
        recorder.onStateChange = { [weak self] in self?.host.setNeedsMenuUpdate() }
        recorder.onError = { [weak self] message in
            self?.host.showPeek(symbol: "exclamationmark.triangle.fill", tint: .orange, text: message)
        }
        recorder.onFinish = { [weak self] url, screen in
            guard let self else { return }
            Task { await self.finishRecording(url, screen: screen) }
        }
    }

    deinit {
        if let terminationObserver { NotificationCenter.default.removeObserver(terminationObserver) }
    }

    func start() {
        isStarted = true
        CaptureFiles.clearTemporary()
        recoverRecordings()
        registerShortcuts()
        if terminationObserver == nil {
            terminationObserver = NotificationCenter.default.addObserver(
                forName: NSApplication.willTerminateNotification, object: nil, queue: nil
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.saveRecordingBeforeExit() }
            }
        }
    }

    func stop() {
        isStarted = false
        shortcuts.unregisterAll()
        // 녹화 중이면 여기까지를 저장한다. 플러그인을 지우는 중이어도 끝날 때까지 살아 있게 붙든다.
        if let saving = recorder.shutDown() {
            Task { [self] in
                await saving.value
                withExtendedLifetime(self) {}
            }
        }
        scrollSession?.cancel()
        scrollSession = nil
        output.stop()
    }

    /// 앱이 끝나기 직전: 녹화 파일이 마무리되기를 (길어도 몇 초) 기다렸다가 저장 폴더로 옮긴다.
    /// 시간 안에 끝나지 않으면 그대로 두고 다음에 켤 때 `recoverRecordings()`가 살린다.
    private func saveRecordingBeforeExit() {
        recorder.shutDown()
        guard recorder.waitForFile(timeout: 8) else { return }
        for url in CaptureFiles.unfinishedRecordings() { CaptureFiles.save(url, to: settings.saveFolder) }
    }

    /// 지난번에 저장하지 못하고 끝난 녹화를 저장 폴더로 옮긴다. 재생할 수 없는 파일은 지운다.
    private func recoverRecordings() {
        guard !recorder.isActive, delivering == 0 else { return }
        let urls = CaptureFiles.unfinishedRecordings()
        guard !urls.isEmpty else { return }
        Task {
            var saved = 0
            for url in urls {
                if (try? await AVURLAsset(url: url).load(.isPlayable)) == true {
                    if CaptureFiles.save(url, to: settings.saveFolder) { saved += 1 }
                } else {
                    try? FileManager.default.removeItem(at: url)
                }
            }
            if saved > 0 { host.showPeek(symbol: "record.circle", tint: .red, text: L("녹화를 저장했습니다")) }
        }
    }

    private func registerShortcuts() {
        guard settings.shortcutsEnabled else {
            shortcuts.unregisterAll()
            host.setNeedsMenuUpdate()
            return
        }
        for action in Action.allCases {
            shortcuts.register(PluginShortcut(id: action.shortcutID, title: action.title, defaultCombo: action.defaultCombo)) { [weak self] in
                self?.perform(action)
            }
        }
        host.setNeedsMenuUpdate()
    }

    // MARK: 메뉴·설정

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "capture", title: L("캡처"), symbol: "camera.viewfinder") { [unowned self] in
            AnyView(CaptureSettingsView(settings: settings, plugin: self, host: host))
        }]
    }

    func menuItems() -> [NSMenuItem] {
        let root = NSMenuItem(title: L("캡처"), action: nil, keyEquivalent: "")
        root.image = NSImage(systemSymbolName: "camera.viewfinder", accessibilityDescription: nil)
        let menu = NSMenu()
        for action in Action.allCases {
            var title = action.title
            if action == .record, recorder.isActive { title = L("녹화 마치기") }
            if action == .scrolling, scrollSession != nil { title = L("스크롤 캡처 마치기") }
            let item = NSMenuItem(title: title, action: #selector(menuAction(_:)), keyEquivalent: "")
            shortcuts.apply(action.shortcutID, to: item)
            item.target = self
            item.representedObject = action.rawValue
            item.image = NSImage(systemSymbolName: action.symbol, accessibilityDescription: nil)
            menu.addItem(item)
            if action == .scrolling || action == .record { menu.addItem(.separator()) }
        }
        menu.addItem(.separator())
        if !output.pins.isEmpty {
            let closePins = NSMenuItem(title: L("고정한 이미지 모두 닫기"), action: #selector(closePins), keyEquivalent: "")
            closePins.target = self
            menu.addItem(closePins)
        }
        let folder = NSMenuItem(title: L("저장 폴더 열기"), action: #selector(openFolder), keyEquivalent: "")
        folder.target = self
        menu.addItem(folder)
        root.submenu = menu
        return [root]
    }

    @objc private func menuAction(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let action = Action(rawValue: raw) else { return }
        // 메뉴가 닫힌 뒤에 찍히도록 조금 늦춘다
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in self?.perform(action) }
    }

    @objc private func closePins() {
        for pin in output.pins { pin.close() }
    }

    @objc private func openFolder() {
        try? CaptureFiles.prepare(folder: settings.saveFolder)
        NSWorkspace.shared.open(settings.saveFolder)
    }

    // MARK: 동작

    func perform(_ action: Action) {
        // 진행 중인 녹화·스크롤 캡처는 같은 단축키로 마친다
        if action == .record, recorder.isActive { return recorder.stop() }
        if action == .scrolling, let session = scrollSession { return session.finish() }
        if action == .color { return pickColor() }
        guard !busy, overlay == nil, scrollSession == nil, !recorder.isActive else { return }
        guard ScreenGrabber.hasPermission else {
            host.showPeek(symbol: "rectangle.dashed.badge.record", tint: .orange, text: L("화면 기록 권한이 필요합니다"))
            ScreenGrabber.requestPermission()
            return
        }
        busy = true
        Task {
            defer { busy = false }
            do {
                switch action {
                case .fullScreen:
                    let screen = NSScreen.underMouse ?? NSScreen.main
                    let shots = try await ScreenGrabber.snapshotScreens(screen.map { [$0] } ?? NSScreen.screens)
                    if let shot = shots.first { output.deliver(image: shot.image, scale: shot.scale, on: shot.screen) }
                case .area, .window:
                    try await select(mode: action == .window ? .window : .area) { result in
                        self.handleImageSelection(result)
                    }
                case .scrolling:
                    try await select(mode: .regionOnly) { result in
                        guard case let .area(shot, rect)? = result else { return }
                        self.startScrolling(shot, rect)
                    }
                case .record:
                    try await select(mode: .record) { result in
                        guard let result else { return }
                        switch result {
                        case let .area(shot, rect): self.recorder.start(on: shot.screen, display: shot.display, rect: rect)
                        case let .fullScreen(shot): self.recorder.start(on: shot.screen, display: shot.display, rect: nil)
                        case .window: break
                        }
                    }
                case .text:
                    try await select(mode: .regionOnly) { result in
                        guard case let .area(shot, rect)? = result, let image = shot.crop(rect) else { return }
                        self.recognizeText(in: image)
                    }
                case .color:
                    break
                }
            } catch {
                host.showPeek(symbol: "exclamationmark.triangle.fill", tint: .orange,
                              text: (error as? LocalizedError)?.errorDescription ?? L("캡처하지 못했습니다"))
            }
        }
    }

    /// 화면을 찍어 두고 선택 화면을 띄운다
    private func select(mode: SelectionMode, then handler: @escaping (SelectionResult?) -> Void) async throws {
        let shots = try await ScreenGrabber.snapshotScreens()
        let overlay = SelectionOverlay(snapshots: shots, mode: mode) { [weak self] result in
            self?.overlay = nil
            handler(result)
        }
        self.overlay = overlay
        overlay.show()
    }

    private func handleImageSelection(_ result: SelectionResult?) {
        guard let result else { return }
        switch result {
        case let .area(shot, rect):
            if let image = shot.crop(rect) { output.deliver(image: image, scale: shot.scale, on: shot.screen) }
        case let .window(info, shot):
            Task {
                do {
                    let (image, scale) = try await ScreenGrabber.captureWindow(id: info.id, shadow: settings.windowShadow)
                    output.deliver(image: image, scale: scale, on: shot.screen)
                } catch {
                    // 창만 따로 찍지 못하면 찍어 둔 화면에서 잘라 낸다
                    let origin = shot.screen.topLeftFrame.origin
                    let local = info.frame.offsetBy(dx: -origin.x, dy: -origin.y)
                    if let image = shot.crop(local) { output.deliver(image: image, scale: shot.scale, on: shot.screen) }
                }
            }
        case let .fullScreen(shot):
            output.deliver(image: shot.image, scale: shot.scale, on: shot.screen)
        }
    }

    private func startScrolling(_ shot: ScreenSnapshot, _ rect: CGRect) {
        let session = ScrollCaptureSession(snapshot: shot, rect: rect) { [weak self] image, scale in
            guard let self else { return }
            self.scrollSession = nil
            self.host.setNeedsMenuUpdate()
            if let image { self.output.deliver(image: image, scale: scale, on: shot.screen) }
        }
        scrollSession = session
        host.setNeedsMenuUpdate()
        session.start()
    }

    private func finishRecording(_ url: URL, screen: NSScreen) async {
        delivering += 1
        defer { delivering -= 1 }
        var file = url
        if isStarted, settings.recordingFormat == .gif {
            host.showPeek(symbol: "photo.stack", tint: .purple, text: L("GIF로 바꾸는 중…"))
            // 다 만들 때까지 원본은 녹화 폴더에 남겨 둔다 (도중에 앱을 끝내면 원본을 저장한다)
            let gif = CaptureFiles.uniqueURL(in: CaptureFiles.temporaryFolder,
                                             name: url.deletingPathExtension().lastPathComponent + ".gif")
            if await VideoTools.makeGIF(from: url, to: gif, fps: min(settings.recordingFPS, 15), maxWidth: 1280) {
                try? FileManager.default.removeItem(at: url)
                file = gif
            }
        }
        guard isStarted else {
            // 플러그인을 껐다: 미리보기 없이 저장만 한다
            let saved = CaptureFiles.save(file, to: settings.saveFolder)
            host.showPeek(symbol: saved ? "record.circle" : "exclamationmark.triangle.fill", tint: saved ? .red : .orange,
                          text: saved ? L("녹화를 저장했습니다") : L("저장 폴더에 쓸 수 없습니다"))
            return
        }
        if !settings.autoSave {
            // 자동 저장을 꺼 두었으면 다른 캡처처럼 임시 폴더에 두고 미리보기에서 고르게 한다
            let temporary = CaptureFiles.uniqueURL(in: CaptureFiles.temporaryFolder, name: file.lastPathComponent)
            if (try? FileManager.default.moveItem(at: file, to: temporary)) != nil { file = temporary }
        }
        await output.deliver(video: file, on: screen)
    }

    // MARK: 글자 인식·색상

    private func recognizeText(in image: CGImage) {
        Task.detached(priority: .userInitiated) {
            let text = TextRecognizer.recognize(image)
            await MainActor.run {
                if text.isEmpty {
                    self.host.showPeek(symbol: "text.viewfinder", tint: .orange, text: L("글자를 찾지 못했습니다"))
                } else {
                    CapturePasteboard.copy(text: text)
                    let preview = text.replacingOccurrences(of: "\n", with: " ")
                    self.host.showPeek(symbol: "text.viewfinder", tint: .blue,
                                       text: L("글자를 복사했습니다: \(String(preview.prefix(40)))"))
                    PluginEvent.post("capture.captured")
                }
            }
        }
    }

    private func pickColor() {
        let host = host
        NSColorSampler().show { color in
            guard let rgb = color?.usingColorSpace(.sRGB) else { return }
            let hex = String(format: "#%02X%02X%02X", Int((rgb.redComponent * 255).rounded()),
                             Int((rgb.greenComponent * 255).rounded()), Int((rgb.blueComponent * 255).rounded()))
            Task { @MainActor in
                CapturePasteboard.copy(text: hex)
                host.showPeek(symbol: "eyedropper", tint: Color(nsColor: rgb), text: L("색상을 복사했습니다: \(hex)"))
            }
        }
    }

    var isRecording: Bool { recorder.isActive }
}

/// Vision으로 이미지 속 글자를 읽는다 (위에서 아래, 왼쪽에서 오른쪽 순서)
enum TextRecognizer {
    static func recognize(_ image: CGImage) -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        if let supported = try? request.supportedRecognitionLanguages() {
            let preferred = Locale.preferredLanguages.compactMap { language in
                supported.first { $0 == language } ?? supported.first { $0.hasPrefix(String(language.prefix(2))) }
            }
            var seen = Set<String>()
            let ordered = (preferred + ["en-US"]).filter { seen.insert($0).inserted }
            request.recognitionLanguages = ordered
        }
        let handler = VNImageRequestHandler(cgImage: image)
        try? handler.perform([request])
        let lines = (request.results ?? []).compactMap { observation -> (CGRect, String)? in
            guard let text = observation.topCandidates(1).first?.string else { return nil }
            return (observation.boundingBox, text)
        }
        // Vision 좌표는 아래가 0이다
        let sorted = lines.sorted { a, b in
            abs(a.0.midY - b.0.midY) > min(a.0.height, b.0.height) / 2 ? a.0.midY > b.0.midY : a.0.minX < b.0.minX
        }
        return sorted.map(\.1).joined(separator: "\n")
    }
}
