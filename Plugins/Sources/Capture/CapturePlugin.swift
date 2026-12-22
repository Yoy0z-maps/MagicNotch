import AppKit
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

        var digit: String {
            switch self {
            case .fullScreen: "3"
            case .area: "4"
            case .window: "5"
            case .scrolling: "6"
            case .record: "7"
            case .text: "8"
            case .color: "9"
            }
        }

        var shortcut: String { "⌥⇧" + digit }
    }

    private let host: any PluginHost
    let settings = CaptureSettings()
    private let output: CaptureOutput
    private let recorder: Recorder
    private var hotKeys: [HotKey] = []
    private(set) var failedShortcuts: Set<Action> = []
    private var overlay: SelectionOverlay?
    private var scrollSession: ScrollCaptureSession?
    private var busy = false

    init(host: any PluginHost) {
        self.host = host
        output = CaptureOutput(settings: settings, host: host)
        recorder = Recorder(settings: settings)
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

    func start() {
        CaptureFiles.clearTemporary()
        registerShortcuts()
    }

    func stop() {
        hotKeys = []
        recorder.cancel()
        scrollSession?.cancel()
        scrollSession = nil
        output.stop()
    }

    private func registerShortcuts() {
        hotKeys = []
        failedShortcuts = []
        guard settings.shortcutsEnabled else { return }
        for action in Action.allCases {
            if let key = HotKey(keyCode: action.keyCode, modifiers: optionKey | shiftKey, handler: { [weak self] in self?.perform(action) }) {
                hotKeys.append(key)
            } else {
                failedShortcuts.insert(action)
            }
        }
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
            let item = NSMenuItem(title: title, action: #selector(menuAction(_:)), keyEquivalent: action.digit)
            item.keyEquivalentModifierMask = settings.shortcutsEnabled ? [.option, .shift] : []
            if !settings.shortcutsEnabled { item.keyEquivalent = "" }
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
        var file = url
        if settings.recordingFormat == .gif {
            host.showPeek(symbol: "photo.stack", tint: .purple, text: L("GIF로 바꾸는 중…"))
            let gif = url.deletingPathExtension().appendingPathExtension("gif")
            if await VideoTools.makeGIF(from: url, to: gif, fps: min(settings.recordingFPS, 15), maxWidth: 1280) {
                try? FileManager.default.removeItem(at: url)
                file = gif
            }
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
