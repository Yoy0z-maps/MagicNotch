#if DEBUG
import AppKit
import MagicNotchKit
import Carbon.HIToolbox
@preconcurrency import ScreenCaptureKit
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
        defer {
            try? FileManager.default.removeItem(at: sandbox)
            UserDefaults(suiteName: "app.magicnotch.snapshot")?.removePersistentDomain(forName: "app.magicnotch.snapshot")
        }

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
            ("2-peek", notch, .peek, .home, { $0.peek = NotchPeek(kind: .clipboard, symbol: "doc.on.clipboard.fill", tint: .green, text: String(localized: "복사됨")) }),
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
            ("5-clipboard-search", notch, .expanded, .clipboard, { $0.clipboardState.query = SampleText.current.receipt.components(separatedBy: " ").first ?? "" }),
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
        // 단축키 화면: 앱 단축키 예시와, macOS 단축키(⇧⌘3)와 겹친 경우 (실제로 등록하지는 않는다)
        let shortcutSamples: [(String, String, KeyCombo?)] = [
            ("app.clipboard", String(localized: "클립보드 기록 열기"), KeyCombo(keyCode: kVK_ANSI_V, modifiers: cmdKey | shiftKey)),
            ("app.notch", String(localized: "노치 열기·닫기"), nil),
            ("app.tray", String(localized: "파일 트레이 열기"), nil),
            ("app.pause", String(localized: "클립보드 기록 일시정지·다시 시작"), nil),
            ("app.settings", String(localized: "설정 열기"), nil),
        ]
        for (id, title, combo) in shortcutSamples {
            services.shortcuts.define(.init(id: id, title: title, group: .app, defaultCombo: combo) {})
        }
        services.shortcuts.set(KeyCombo(keyCode: kVK_ANSI_3, modifiers: cmdKey | shiftKey), for: "app.tray")
        for pane in SettingsPane.allCases {
            let selection = SettingsSelection()
            selection.pane = pane.rawValue
            renderView(SettingsView(services: services, selection: selection), size: CGSize(width: 780, height: 580),
                       to: outputDirectory.appending(path: "settings-\(pane.rawValue).png"))
        }
        // 첫 실행 안내: 단계마다, 일부는 완료 표시가 켜진 상태로
        for step in OnboardingModel.Step.allCases {
            let onboarding = OnboardingModel(services: services)
            onboarding.step = step
            if step == .notch { onboarding.complete(step) }
            renderView(OnboardingView(model: onboarding), size: CGSize(width: 600, height: 560),
                       to: outputDirectory.appending(path: "onboarding-\(step.rawValue)-\(step).png"))
            onboarding.stop()
        }
        // 플러그인 설치 직후 권한 안내 (아직 허용 안 함 / 하나 허용함)
        for (suffix, granted) in [("none", Set<PluginSetupPermission>()), ("partial", [PluginSetupPermission.accessibility])] {
            let model = PluginPermissionModel(name: "Capture", symbol: "camera.viewfinder",
                                              permissions: [.accessibility, .screenRecording], later: ["microphone", "camera"])
            model.debugGranted = granted
            // 화면 밖 창은 어두운 모드의 창 배경을 그리지 못하므로 밝은 모드로 그린다
            renderView(PluginPermissionView(model: model) {}.background(Color.white).environment(\.colorScheme, .light),
                       size: CGSize(width: 440, height: 380),
                       to: outputDirectory.appending(path: "plugin-permissions-\(suffix).png"))
        }
        print("snapshots → \(outputDirectory.path)")
    }

    /// 실제 데이터·키체인과 분리된 임시 폴더·설정으로 서비스를 만들고 예시 데이터를 채운다
    static func makeServices() -> (AppServices, URL) {
        let sandbox = FileManager.default.temporaryDirectory.appending(path: "magicnotch-snapshot-\(UUID().uuidString)")
        let defaults = UserDefaults(suiteName: "app.magicnotch.snapshot")!
        defaults.removePersistentDomain(forName: "app.magicnotch.snapshot")
        let services = AppServices(sandboxDirectory: sandbox, defaults: defaults)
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

    /// 화면 밖에 띄운 창을 창 서버가 그린 모습 그대로 PNG로 (도구 막대 포함). 이 창만 찍고 실제 화면은 찍지 않는다.
    static func captureWindow(_ window: NSWindow, to url: URL) {
        window.setFrameOrigin(NSPoint(x: -30000, y: -30000))
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(1.2))
        let id = CGWindowID(window.windowNumber)
        var captured: CGImage?
        var done = false
        Task.detached {
            if let content = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false),
               let scWindow = content.windows.first(where: { $0.windowID == id }) {
                let filter = SCContentFilter(desktopIndependentWindow: scWindow)
                let config = SCStreamConfiguration()
                config.width = Int(filter.contentRect.width * CGFloat(filter.pointPixelScale))
                config.height = Int(filter.contentRect.height * CGFloat(filter.pointPixelScale))
                config.ignoreShadowsSingleWindow = true
                config.showsCursor = false  // 그릴 때의 실제 마우스 포인터가 찍히지 않게
                let image = try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
                await MainActor.run { captured = image }
            }
            await MainActor.run { done = true }
        }
        let deadline = Date().addingTimeInterval(10)
        while !done, Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
        if let captured {
            try? NSBitmapImageRep(cgImage: captured).representation(using: .png, properties: [:])?.write(to: url)
        } else if let view = window.contentView, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
            view.cacheDisplay(in: view.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: url)
        }
        window.orderOut(nil)
    }

    static func renderView<V: View>(_ view: V, size: CGSize, to url: URL) {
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
        let sample = SampleText.current
        let clipboard = services.clipboard
        clipboard.insertSample(text(sample.address, app: sample.notes, bundle: "com.apple.Notes", minutesAgo: 600, pinned: true), tags: [sample.addressTag])
        clipboard.insertSample(text("https://developer.apple.com/documentation/swiftui/glass", app: "Safari", bundle: "com.apple.Safari", minutesAgo: 90))

        let image = NSImage(size: NSSize(width: 320, height: 200), flipped: false) { rect in
            NSColor.systemTeal.setFill(); rect.fill()
            (sample.receipt as NSString).draw(at: NSPoint(x: 20, y: 90), withAttributes: [.font: NSFont.boldSystemFont(ofSize: 26), .foregroundColor: NSColor.white])
            return true
        }
        if let tiff = image.tiffRepresentation, let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
            let item = ClipboardItem(kind: .image, text: nil, hasPayload: true, contentHash: SHA256.hex(png), byteSize: png.count,
                                     imagePixelWidth: 640, imagePixelHeight: 400, createdAt: now.addingTimeInterval(-40 * 60),
                                     sourceBundleID: "com.apple.Preview", sourceAppName: sample.preview)
            clipboard.insertSample(item, payload: ClipboardPayload(representations: [.init(type: "public.png", data: png)]), ocr: sample.receipt)
        }
        clipboard.insertSample(text("let notch = NotchWindow(screen: screen)\nnotch.orderFrontRegardless()", app: "Xcode", bundle: "com.apple.dt.Xcode", minutesAgo: 12, favorite: true), tags: [sample.codeTag])
        clipboard.insertSample(text(sample.meeting, app: sample.calendar, bundle: "com.apple.iCal", minutesAgo: 3, kind: .richText), tags: [sample.workTag])
        clipboard.insertSample(text(sample.message, app: sample.messages, bundle: "com.apple.MobileSMS", minutesAgo: 0.5))

        services.tray.add([
            URL(filePath: "/Applications/Safari.app"),
            URL(filePath: "/System/Library/CoreServices/Finder.app"),
            URL(filePath: "/etc/hosts"),
        ])
    }
}

/// 스냅샷·README 스크린샷용 예시 클립보드 내용. 앱이 고른 언어(-AppleLanguages)에 맞춘다.
/// 주소·내용은 모두 지어낸 예시다.
struct SampleText {
    let address, addressTag, notes, receipt, preview, codeTag, meeting, calendar, workTag, message, messages: String

    static var current: SampleText {
        let lang = Bundle.main.preferredLocalizations.first ?? "en"
        return all[lang] ?? all["en"]!
    }

    static let all: [String: SampleText] = [
        "ko": .init(address: "서울특별시 강남구 테헤란로 123, 5층", addressTag: "주소", notes: "메모", receipt: "카페 영수증 4,500원", preview: "미리보기",
                    codeTag: "코드", meeting: "내일 오후 3시 회의 — 디자인 리뷰 자료 준비", calendar: "캘린더", workTag: "업무",
                    message: "안녕하세요! 보내주신 자료 잘 받았습니다.", messages: "메시지"),
        "en": .init(address: "123 Market Street, Suite 500, San Francisco, CA", addressTag: "address", notes: "Notes", receipt: "Café receipt $4.50", preview: "Preview",
                    codeTag: "code", meeting: "Meeting tomorrow at 3 PM — prep the design review", calendar: "Calendar", workTag: "work",
                    message: "Hi! Got the files you sent, thanks.", messages: "Messages"),
        "ja": .init(address: "東京都渋谷区神南1-2-3 5階", addressTag: "住所", notes: "メモ", receipt: "カフェのレシート ¥480", preview: "プレビュー",
                    codeTag: "コード", meeting: "明日15時の会議 — デザインレビュー資料を準備", calendar: "カレンダー", workTag: "仕事",
                    message: "こんにちは！資料を受け取りました。", messages: "メッセージ"),
        "zh-Hans": .init(address: "上海市浦东新区世纪大道 100 号 5 楼", addressTag: "地址", notes: "备忘录", receipt: "咖啡收据 ¥32", preview: "预览",
                         codeTag: "代码", meeting: "明天下午 3 点开会 — 准备设计评审资料", calendar: "日历", workTag: "工作",
                         message: "你好！资料已收到，谢谢。", messages: "信息"),
        "zh-Hant": .init(address: "台北市信義區市府路 45 號 5 樓", addressTag: "地址", notes: "備忘錄", receipt: "咖啡收據 NT$120", preview: "預覽程式",
                         codeTag: "程式碼", meeting: "明天下午 3 點開會 — 準備設計審查資料", calendar: "行事曆", workTag: "工作",
                         message: "你好！資料已收到，謝謝。", messages: "訊息"),
        "es": .init(address: "Calle Mayor 28, 5.º, Madrid", addressTag: "dirección", notes: "Notas", receipt: "Recibo del café 3,50 €", preview: "Vista Previa",
                    codeTag: "código", meeting: "Reunión mañana a las 15:00 — preparar la revisión de diseño", calendar: "Calendario", workTag: "trabajo",
                    message: "¡Hola! Recibí los archivos, gracias.", messages: "Mensajes"),
        "fr": .init(address: "12 rue des Lilas, 75011 Paris", addressTag: "adresse", notes: "Notes", receipt: "Reçu café 3,50 €", preview: "Aperçu",
                    codeTag: "code", meeting: "Réunion demain à 15 h — préparer la revue design", calendar: "Calendrier", workTag: "travail",
                    message: "Bonjour ! J’ai bien reçu les fichiers.", messages: "Messages"),
        "de": .init(address: "Lindenstraße 10, 10117 Berlin", addressTag: "Adresse", notes: "Notizen", receipt: "Café-Beleg 3,50 €", preview: "Vorschau",
                    codeTag: "Code", meeting: "Meeting morgen um 15 Uhr – Design-Review vorbereiten", calendar: "Kalender", workTag: "Arbeit",
                    message: "Hallo! Die Dateien sind angekommen, danke.", messages: "Nachrichten"),
        "pt-BR": .init(address: "Rua das Flores, 1000, 5º andar, São Paulo", addressTag: "endereço", notes: "Notas", receipt: "Recibo do café R$ 9,50", preview: "Pré-Visualização",
                       codeTag: "código", meeting: "Reunião amanhã às 15h — preparar a revisão de design", calendar: "Calendário", workTag: "trabalho",
                       message: "Oi! Recebi os arquivos, obrigado.", messages: "Mensagens"),
        "ru": .init(address: "Москва, ул. Садовая, д. 7, 5 этаж", addressTag: "адрес", notes: "Заметки", receipt: "Чек из кафе 250 ₽", preview: "Просмотр",
                    codeTag: "код", meeting: "Встреча завтра в 15:00 — подготовить дизайн-ревью", calendar: "Календарь", workTag: "работа",
                    message: "Привет! Файлы получил, спасибо.", messages: "Сообщения"),
    ]
}
#endif
