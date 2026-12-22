#if DEBUG
import AppKit
import CryptoKit
import MagicNotchCore
import SwiftUI

/// `MagicNotch --snapshot <폴더>`: 노치 화면을 상태별로 PNG로 그려 저장하고 끝낸다.
/// 화면 녹화 권한 없이 UI를 확인하기 위한 디버그 도구. 실제 데이터·키체인은 건드리지 않는다.
@MainActor
enum Snapshotter {
    static func run(outputDirectory: URL) {
        NSApplication.shared.setActivationPolicy(.prohibited)
        try? FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)

        let (services, sandbox) = makeServices()
        defer { try? FileManager.default.removeItem(at: sandbox) }

        let notchScreen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        func notchGeometry(_ preset: NotchSizePreset) -> NotchGeometry {
            NotchGeometry(hasNotch: true, collapsedSize: CGSize(width: 185, height: 32), topOffset: 0,
                          expandedSize: preset.expandedSize, screenFrame: notchScreen)
        }
        let notch = notchGeometry(.max)
        let island = NotchGeometry(hasNotch: false, collapsedSize: CGSize(width: 190, height: 32), topOffset: 6,
                                   expandedSize: NotchSizePreset.max.expandedSize, screenFrame: notchScreen)

        func playSample(_ playing: Bool) { Snapshotter.playSample(services, playing: playing) }
        func noMedia() { services.media.setSample(nil, artwork: nil, playing: false, position: 0) }

        let shots: [(String, NotchGeometry, NotchViewModel.State, NotchTab, (NotchViewModel) -> Void)] = [
            ("1-collapsed", notch, .collapsed, .home, { _ in }),
            ("2-peek", notch, .peek, .home, { $0.peek = NotchPeek(kind: .clipboard, symbol: "doc.on.clipboard.fill", tint: .green, text: "복사됨") }),
            ("2b-volume", notch, .peek, .home, { $0.peek = NotchPeek(kind: .volume, symbol: "speaker.wave.2.fill", tint: .white, progress: 0.56) }),
            ("2c-airpods", notch, .peek, .home, { $0.peek = NotchPeek(kind: .audioDevice, symbol: "airpods.pro", tint: .white, text: "L 80% · R 75%") }),
            ("3-home", notch, .expanded, .home, { _ in }),
            ("3b-home-media", notch, .expanded, .home, { _ in playSample(true) }),
            ("3c-live-activity", notch, .collapsed, .home, { _ in playSample(true) }),
            ("3d-home-medium", notchGeometry(.medium), .expanded, .home, { _ in playSample(false) }),
            ("3e-home-small", notchGeometry(.small), .expanded, .home, { _ in playSample(true) }),
            ("3f-clipboard-small", notchGeometry(.small), .expanded, .clipboard, { _ in noMedia() }),
            ("3h-small-idle", notchGeometry(.small), .expanded, .home, { _ in noMedia() }),
            ("3i-small-paused", notchGeometry(.small), .expanded, .home, { _ in playSample(false) }),
            ("3g-header-hud", notch, .expanded, .clipboard, { $0.peek = NotchPeek(kind: .brightness, symbol: "sun.max.fill", tint: .yellow, progress: 0.8) }),
            ("4-clipboard", notch, .expanded, .clipboard, { $0.clipboardState.selectedIndex = 1 }),
            ("5-clipboard-search", notch, .expanded, .clipboard, { $0.clipboardState.query = "영수증" }),
            ("6-tags", notch, .expanded, .clipboard, { model in
                model.clipboardState.editingTagsFor = services.clipboard.items.first?.id
            }),
            ("7-tray", notch, .expanded, .tray, { _ in }),
            ("8-island-collapsed", island, .collapsed, .home, { _ in }),
            ("9-island-clipboard", island, .expanded, .clipboard, { _ in }),
        ]

        for (name, geometry, state, tab, configure) in shots {
            // 실제 앱처럼 설정의 크기와 노치 크기를 맞춘다 (홈 "자동" 구성이 크기를 따라가므로)
            services.settings.sizePreset = NotchSizePreset.allCases.first { $0.expandedSize == geometry.expandedSize } ?? .max
            let model = NotchViewModel(geometry: geometry, services: services)
            model.state = state
            model.tab = tab
            configure(model)
            render(model, to: outputDirectory.appending(path: "\(name).png"))
        }
        noMedia()
        for pane in [SettingsPane.general, .appearance, .mediaHUD, .sound, .layout] {
            renderView(SettingsView(services: services, initialPane: pane), size: CGSize(width: 780, height: 580),
                       to: outputDirectory.appending(path: "settings-\(pane.rawValue).png"))
        }
        print("snapshots → \(outputDirectory.path)")
    }

    /// 실제 데이터·키체인과 분리된 임시 폴더·설정으로 서비스를 만들고 예시 데이터를 채운다
    static func makeServices() -> (AppServices, URL) {
        let sandbox = FileManager.default.temporaryDirectory.appending(path: "magicnotch-snapshot-\(UUID().uuidString)")
        let defaults = UserDefaults(suiteName: "app.magicnotch.snapshot")!
        defaults.removePersistentDomain(forName: "app.magicnotch.snapshot")
        let services = AppServices(sandboxDirectory: sandbox, defaults: defaults, withMagic: true)
        services.clipboard.openRepository()
        services.battery.refresh(notify: false)
        seed(services)
        return (services, sandbox)
    }

    /// 예시 곡 (가상의 곡·가수)
    static func playSample(_ services: AppServices, playing: Bool) {
        let artwork = NSImage(size: NSSize(width: 300, height: 300), flipped: false) { rect in
            NSGradient(colors: [.systemPink, .systemOrange, .systemPurple])?.draw(in: rect, angle: 45)
            return true
        }
        services.media.setSample(
            .init(id: "1", title: "Midnight Drive", artist: "Aurora Lane", album: "Afterglow", duration: 253, player: .music),
            artwork: artwork, playing: playing, position: 96
        )
    }

    private static func render(_ model: NotchViewModel, to url: URL) {
        let size = model.geometry.windowFrame.size
        let rect = NSRect(origin: .zero, size: size)
        let root = ZStack(alignment: .top) {
            // 메뉴 막대 비슷한 배경 위에 그려서 검은 노치가 보이게
            LinearGradient(colors: [Color(white: 0.93), Color(white: 0.78)], startPoint: .top, endPoint: .bottom)
            Rectangle().fill(Color(white: 0.97)).frame(height: 32)
            NotchRootView(model: model)
        }
        .frame(width: size.width, height: size.height)

        let hosting = NSHostingView(rootView: root)
        hosting.frame = rect
        let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: size.width, height: size.height),
                              styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = hosting
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        hosting.layoutSubtreeIfNeeded()
        hosting.display()

        guard let rep = hosting.bitmapImageRepForCachingDisplay(in: rect) else { return }
        hosting.cacheDisplay(in: rect, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
        window.orderOut(nil)
    }

    private static func renderView<V: View>(_ view: V, size: CGSize, to url: URL) {
        let rect = NSRect(origin: .zero, size: size)
        let hosting = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
        hosting.frame = rect
        let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: size.width, height: size.height),
                              styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = hosting
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(0.8))
        hosting.layoutSubtreeIfNeeded()
        hosting.display()
        guard let rep = hosting.bitmapImageRepForCachingDisplay(in: rect) else { return }
        hosting.cacheDisplay(in: rect, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
        window.orderOut(nil)
    }

    private static func seed(_ services: AppServices) {
        let now = Date()
        func text(_ value: String, app: String, bundle: String, minutesAgo: Double, pinned: Bool = false, favorite: Bool = false, kind: ClipboardItem.Kind = .text) -> ClipboardItem {
            ClipboardItem(kind: kind, text: value, hasPayload: false, contentHash: SHA256.hex(Data(value.utf8)),
                          byteSize: value.utf8.count, createdAt: now.addingTimeInterval(-minutesAgo * 60),
                          sourceBundleID: bundle, sourceAppName: app, isPinned: pinned, isFavorite: favorite)
        }
        let clipboard = services.clipboard
        clipboard.insertSample(text("서울특별시 강남구 테헤란로 123, 5층", app: "메모", bundle: "com.apple.Notes", minutesAgo: 600, pinned: true), tags: ["주소"])
        clipboard.insertSample(text("https://developer.apple.com/documentation/swiftui/glass", app: "Safari", bundle: "com.apple.Safari", minutesAgo: 90))

        let image = NSImage(size: NSSize(width: 320, height: 200), flipped: false) { rect in
            NSColor.systemTeal.setFill(); rect.fill()
            ("카페 영수증 4,500원" as NSString).draw(at: NSPoint(x: 20, y: 90), withAttributes: [.font: NSFont.boldSystemFont(ofSize: 26), .foregroundColor: NSColor.white])
            return true
        }
        if let tiff = image.tiffRepresentation, let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
            let item = ClipboardItem(kind: .image, text: nil, hasPayload: true, contentHash: SHA256.hex(png), byteSize: png.count,
                                     imagePixelWidth: 640, imagePixelHeight: 400, createdAt: now.addingTimeInterval(-40 * 60),
                                     sourceBundleID: "com.apple.Preview", sourceAppName: "미리보기")
            clipboard.insertSample(item, payload: ClipboardPayload(representations: [.init(type: "public.png", data: png)]), ocr: "카페 영수증 4,500원")
        }
        clipboard.insertSample(text("let notch = NotchWindow(screen: screen)\nnotch.orderFrontRegardless()", app: "Xcode", bundle: "com.apple.dt.Xcode", minutesAgo: 12, favorite: true), tags: ["코드"])
        clipboard.insertSample(text("내일 오후 3시 회의 — 디자인 리뷰 자료 준비", app: "캘린더", bundle: "com.apple.iCal", minutesAgo: 3, kind: .richText), tags: ["업무"])
        clipboard.insertSample(text("안녕하세요! 보내주신 자료 잘 받았습니다.", app: "메시지", bundle: "com.apple.MobileSMS", minutesAgo: 0.5))

        services.tray.add([
            URL(filePath: "/Applications/Safari.app"),
            URL(filePath: "/System/Library/CoreServices/Finder.app"),
            URL(filePath: "/etc/hosts"),
        ])
    }
}
#endif
