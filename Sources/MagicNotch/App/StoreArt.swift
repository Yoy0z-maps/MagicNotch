#if DEBUG
import AppKit
import MagicNotchKit
import SwiftUI

/// MagicNotch --store-art <플러그인 폴더> <출력 폴더>
/// 플러그인 스토어에 올릴 그림을 그린다 (출력 폴더/<플러그인 ID>/<이름>.png, 1600×1000 포인트).
/// 디버그 빌드 플러그인의 예시 그림(debugRenderSamples:)과 실제 설정 화면, SwiftUI로 그린 설명 그림을 쓴다.
/// 실제 화면·사용자 데이터는 쓰지 않는다. 영어로 실행한다 (-AppleLanguages "(en)").
@MainActor
enum StoreArt {
    static let size = CGSize(width: 1600, height: 1000)

    static func run(plugins directory: URL, output: URL) -> Int32 {
        // 설정 화면이 사용자 설정을 읽지 않도록 기본값으로 덮는다 (저장 위치 등)
        // (명령줄 인수 -AppleLanguages도 같은 곳에 있으므로 합쳐서 넣는다)
        var arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        arguments.merge([
            "compress.destination": "beside", "compress.nameEncoding": "utf8", "compress.extractEncoding": "auto",
            "menuBarAutoHideSeconds": 10,
            // 설정 화면을 켜진 모습으로 (플러그인을 켜지는 않는다: start()를 부르지 않음)
            "magicSoundsEnabled": true,
        ]) { _, new in new }
        UserDefaults.standard.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)

        let host = SnapshotPluginHost()
        host.assumesTrusted = true
        let raw = output.appending(path: "_samples")
        try? FileManager.default.createDirectory(at: raw, withIntermediateDirectories: true)
        var plugins: [String: any MagicNotchPlugin] = [:]
        for url in ((try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? [])
            where url.pathExtension == "mnplugin" {
            guard let info = PluginManager.readInfo(at: url), let bundle = Bundle(url: url),
                  (try? bundle.loadAndReturnError()) != nil,
                  let type = bundle.principalClass as? any MagicNotchPlugin.Type else {
                print("✗ \(url.lastPathComponent)"); return 1
            }
            let plugin = type.init(host: host)
            plugins[info.id] = plugin
            let selector = NSSelectorFromString("debugRenderSamples:")
            if let object = plugin as? NSObject, object.responds(to: selector) {
                object.perform(selector, with: raw as NSURL)
            }
        }
        func sample(_ name: String) -> NSImage? { NSImage(contentsOf: raw.appending(path: name)) }
        func pane(_ id: String, _ paneID: String) -> AnyView? {
            plugins[id]?.settingsPanes.first { $0.id == paneID }?.content()
        }
        func write<V: View>(_ id: String, _ name: String, _ view: V) {
            let folder = output.appending(path: id)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            Snapshotter.renderView(view, size: size, to: folder.appending(path: "\(name).png"))
            print("  \(id)/\(name).png")
        }

        // 창 정렬
        write("windowsnap", "1-snap", ArtCanvas(colors: [.indigo, .blue]) { SnapIllustration() })
        write("windowsnap", "2-layouts", ArtCanvas(colors: [.blue, .teal]) { LayoutGrid() })
        if let pane = pane("windowsnap", "windowsnap") {
            write("windowsnap", "3-settings", ArtCanvas(colors: [.indigo, .purple]) { SettingsWindow(title: "Window Snap", content: pane) })
        }
        // 메뉴 막대 정리
        write("menubartidy", "1-menubar", ArtCanvas(colors: [.purple, .pink]) { MenuBarIllustration() })
        if let pane = pane("menubartidy", "menubartidy") {
            write("menubartidy", "2-settings", ArtCanvas(colors: [.indigo, .purple]) { SettingsWindow(title: "Menu Bar Tidy", content: pane, height: 430) })
        }
        // 캡처
        if let editor = sample("capture-editor.png") {
            write("capture", "1-editor", ArtCanvas(colors: [.orange, .pink]) { ImageCard(image: editor, maxWidth: 1340) })
        }
        if let framed = sample("capture-export-background.png") {
            write("capture", "2-background", ArtCanvas(colors: [.teal, .indigo]) { ImageCard(image: framed, maxWidth: 1240, chrome: false) })
        }
        if let quick = sample("capture-quick-access.png") {
            write("capture", "3-quick-access", ArtCanvas(colors: [.pink, .purple]) { DesktopWith(corner: quick) })
        }
        // 매직
        write("magic", "1-clap", ArtCanvas(colors: [.purple, .indigo]) { MagicIllustration() })
        if let pane = pane("magic", "magic.sound") {
            write("magic", "2-sounds", ArtCanvas(colors: [.indigo, .blue]) { SettingsWindow(title: "Sounds", content: pane) })
        }
        // 작업 공간 · iPhone 근접 감지 · 이벤트 사운드 (1.3부터 매직을 나눈 것)
        write("workspace", "1-workspace", ArtCanvas(colors: [.purple, .indigo]) { WorkspaceIllustration() })
        if let pane = pane("workspace", "workspace") {
            write("workspace", "2-settings", ArtCanvas(colors: [.indigo, .blue]) { SettingsWindow(title: "Workspace", content: pane) })
        }
        write("proximity", "1-proximity", ArtCanvas(colors: [.teal, .blue]) { ProximityIllustration() })
        if let pane = pane("proximity", "proximity") {
            write("proximity", "2-settings", ArtCanvas(colors: [.blue, .indigo]) { SettingsWindow(title: "iPhone Proximity", content: pane) })
        }
        if let pane = pane("eventsounds", "eventsounds") {
            write("eventsounds", "1-sounds", ArtCanvas(colors: [.indigo, .purple]) { SettingsWindow(title: "Event Sounds", content: pane) })
        }
        // 압축
        if let window = sample("compress-window.png") {
            write("compress", "1-window", ArtCanvas(colors: [.blue, .indigo]) { CompressWindowArt(window: window, busy: sample("compress-window-busy.png")) })
        }
        write("compress", "2-names", ArtCanvas(colors: [.teal, .blue]) { NamesIllustration() })
        if let pane = pane("compress", "compress") {
            write("compress", "3-settings", ArtCanvas(colors: [.indigo, .purple]) { SettingsWindow(title: "Compress", content: pane) })
        }
        // 노치 안 플러그인 화면: 실제 노치 화면에 플러그인 화면(예시 값)을 띄운다. 임시 폴더·설정의 서비스를 쓴다.
        // 위쪽 막대에는 노치 화면이 있는 플러그인 버튼을 함께 보인다 (자기 것이 맨 앞)
        let panelOrder = ["memo", "keepawake", "stopwatch", "systemmonitor", "battery", "keyclean"]
        let allPanels = panelOrder.compactMap { (plugins[$0] as? PluginNotchPanels)?.notchPanels.first }
        func notchArt(_ id: String, _ name: String, colors: [Color], preset: NotchSizePreset = .medium,
                      collapsed live: PluginLiveActivity? = nil) {
            guard let panel = (plugins[id] as? PluginNotchPanels)?.notchPanels.first else { return }
            let (services, sandbox) = Snapshotter.makeServices()
            services.media.setSample(nil, artwork: nil, playing: false, position: 0)
            services.settings.sizePreset = preset
            let geometry = NotchGeometry(hasNotch: true, collapsedSize: CGSize(width: 185, height: 32), topOffset: 0,
                                         expandedSize: preset.expandedSize,
                                         screenFrame: CGRect(x: 0, y: 0, width: 1512, height: 982))
            let model = NotchViewModel(geometry: geometry, services: services)
            model.debugPluginPanels = [panel] + allPanels.filter { $0.id != panel.id }
            if let live {
                model.debugLiveActivity = live
                model.state = .collapsed
            } else {
                model.state = .expanded
                model.pluginPanelID = panel.id
            }
            // 노치 둘레만 잘라 크게 보인다 (접힌 노치는 더 크게)
            // 접힌 노치는 메뉴 막대 띠만 보인다
            let stage = live == nil ? CGSize(width: 900, height: preset == .max ? 380 : 330) : CGSize(width: 640, height: 44)
            let scale: CGFloat = live == nil ? (preset == .max ? 1.4 : 1.5) : 2.3
            write(id, name, ArtCanvas(colors: colors) {
                Desktop(size: stage) { NotchStage(model: model) }
                    .environment(\.colorScheme, .dark)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .scaleEffect(scale)
                    .frame(width: stage.width * scale, height: stage.height * scale)
                    .shadow(color: .black.opacity(0.35), radius: 30, y: 18)
            })
            try? FileManager.default.removeItem(at: sandbox)
            UserDefaults(suiteName: "app.magicnotch.snapshot")?.removePersistentDomain(forName: "app.magicnotch.snapshot")
        }
        func settingsArt(_ id: String, _ paneID: String, _ name: String, title: String, height: CGFloat = 800) {
            guard let pane = pane(id, paneID) else { return }
            write(id, name, ArtCanvas(colors: [.indigo, .purple]) { SettingsWindow(title: title, content: pane, height: height) })
        }
        // 개발용 크기 점검: MN_PANEL_SIZES=1이면 노치 화면이 있는 플러그인을 Small·Medium·Max로 그리고 끝낸다
        // (스토어 그림은 그리지 않는다. 출력: <출력 폴더>/<플러그인 ID>/size-<크기>.png)
        if ProcessInfo.processInfo.environment["MN_PANEL_SIZES"] != nil {
            for id in panelOrder {
                for preset in NotchSizePreset.allCases {
                    notchArt(id, "size-\(preset.rawValue)", colors: [.gray, .indigo], preset: preset)
                }
            }
            return 0
        }

        // 메모
        notchArt("memo", "1-notch", colors: [.orange, .pink])
        settingsArt("memo", "memo", "2-settings", title: "Memo", height: 760)
        // 잠자기 방지
        notchArt("keepawake", "1-notch", colors: [.orange, .red])
        notchArt("keepawake", "2-live", colors: [.yellow, .orange],
                 collapsed: PluginLiveActivity(symbol: "cup.and.heat.waves.fill", tint: .orange,
                                               timerInterval: Date()...Date().addingTimeInterval(32 * 60 + 14), countsDown: true,
                                               progress: 0.54, panelID: "keepawake"))
        settingsArt("keepawake", "keepawake", "3-settings", title: "Keep Awake", height: 960)
        // 스톱워치
        notchArt("stopwatch", "1-notch", colors: [.red, .orange])
        notchArt("stopwatch", "2-live", colors: [.pink, .red],
                 collapsed: PluginLiveActivity(symbol: "brain.head.profile", tint: .red,
                                               timerInterval: Date()...Date().addingTimeInterval(18 * 60 + 42), countsDown: true,
                                               progress: 0.25, panelID: "stopwatch"))
        settingsArt("stopwatch", "stopwatch", "3-settings", title: "Stopwatch")
        // 시스템 모니터
        notchArt("systemmonitor", "1-notch", colors: [.teal, .blue])
        settingsArt("systemmonitor", "systemmonitor", "2-settings", title: "System Monitor", height: 580)
        // 메뉴 막대 친구
        write("buddy", "1-characters", ArtCanvas(colors: [.indigo, .purple]) { BuddyIllustration(image: sample, rows: [
            [("wand", 3), ("cat", 1), ("dog", 2), ("guineaPig", 1), ("fish", 1)],
            [("rabbit", 1), ("dragon", 3), ("rocket", 2), ("ufo", 2), ("ghost", 2)],
        ]) })
        write("buddy", "2-effects", ArtCanvas(colors: [.orange, .pink]) { BuddyIllustration(image: sample, rows: ["wand", "cat", "rocket"].map { name in
            (0..<4).map { (name, $0) }
        }, header: ["5%", "30%", "60%", "90%"]) })
        settingsArt("buddy", "buddy", "3-settings", title: "Menu Bar Buddy", height: 640)
        // 배터리
        notchArt("battery", "1-notch", colors: [.green, .teal])
        settingsArt("battery", "battery", "2-settings", title: "Battery", height: 680)
        // 키보드 청소
        if let overlay = sample("keyclean-overlay.png") {
            write("keyclean", "1-cleaning", ArtCanvas(colors: [.cyan, .blue]) {
                FakeDesktop {
                    ZStack {
                        SampleWindow(title: "Notes", tint: .yellow, lines: 9)
                            .padding(.horizontal, 160).padding(.top, 60).padding(.bottom, 120)
                        Image(nsImage: overlay).resizable().scaledToFill()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .clipped()
                    }
                }
                .frame(width: 1360, height: 840)
            })
        }
        notchArt("keyclean", "2-notch", colors: [.blue, .indigo])
        settingsArt("keyclean", "keyclean", "3-settings", title: "Keyboard Clean", height: 580)
        // 파일 변환
        if let window = sample("convert-window.png") {
            write("convert", "1-window", ArtCanvas(colors: [.purple, .blue]) { ImageCard(image: window, maxWidth: 620) })
        }
        settingsArt("convert", "convert", "2-settings", title: "File Convert")
        try? FileManager.default.removeItem(at: raw)
        return 0
    }
}

// MARK: 공통

private struct ArtCanvas<Content: View>: View {
    let colors: [Color]
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            LinearGradient(colors: colors.map { $0.opacity(0.85) }, startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [.white.opacity(0.25), .clear], center: .topLeading, startRadius: 0, endRadius: 900)
            content
        }
        .frame(width: StoreArt.size.width, height: StoreArt.size.height)
        .environment(\.colorScheme, .light)
    }
}

/// 메뉴 막대 친구: 단계별 캐릭터 그림(플러그인이 그린 buddy-<캐릭터>-<단계>.png)을 표처럼 늘어놓는다
private struct BuddyIllustration: View {
    let image: (String) -> NSImage?
    let rows: [[(name: String, tier: Int)]]
    var header: [String] = []

    var body: some View {
        VStack(spacing: 28) {
            if !header.isEmpty {
                HStack(spacing: 28) {
                    ForEach(header, id: \.self) { text in
                        Text(verbatim: "CPU " + text).font(.system(size: 30, weight: .semibold)).monospacedDigit()
                            .foregroundStyle(.white).frame(width: 250)
                    }
                }
            }
            ForEach(rows.indices, id: \.self) { row in
                HStack(spacing: 28) {
                    ForEach(rows[row].indices, id: \.self) { column in
                        let cell = rows[row][column]
                        Group {
                            if let picture = image("buddy-\(cell.name)-\(cell.tier).png") {
                                Image(nsImage: picture).resizable().interpolation(.high).scaledToFit()
                            }
                        }
                        .frame(width: 200, height: 130)
                        .frame(width: 250, height: 200)
                        .background(Color(white: 0.12), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                    }
                }
            }
        }
    }
}

private struct WindowChrome<Content: View>: View {
    var title: String = ""
    var dark = false
    /// 내용 크기에 맞춘다 (false면 주어진 자리를 채운다)
    var hugsContent = true
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Circle().fill(Color(red: 1, green: 0.37, blue: 0.34)).frame(width: 12, height: 12)
                Circle().fill(Color(red: 1, green: 0.74, blue: 0.18)).frame(width: 12, height: 12)
                Circle().fill(Color(red: 0.16, green: 0.79, blue: 0.25)).frame(width: 12, height: 12)
                Spacer()
                Text(verbatim: title).font(.system(size: 13, weight: .semibold)).foregroundStyle(dark ? .white.opacity(0.8) : .black.opacity(0.7))
                Spacer()
                Color.clear.frame(width: 52, height: 12)
            }
            .padding(.horizontal, 14)
            .frame(height: 36)
            .background(dark ? Color(white: 0.17) : Color(white: 0.93))
            content
        }
        .fixedSize(horizontal: hugsContent, vertical: hugsContent)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.black.opacity(0.15)))
        .shadow(color: .black.opacity(0.35), radius: 30, y: 18)
    }
}

private struct SettingsWindow: View {
    let title: String
    let content: AnyView
    var height: CGFloat = 800

    var body: some View {
        WindowChrome(title: title) {
            content
                .frame(width: 640, height: height, alignment: .top)
                .background(Color(nsColor: .windowBackgroundColor))
                .environment(\.controlActiveState, .key)
                .environment(\.appearsActive, true)
        }
    }
}

private struct ImageCard: View {
    let image: NSImage
    let maxWidth: CGFloat
    var chrome = true

    var body: some View {
        let aspect = image.size.height / max(image.size.width, 1)
        Image(nsImage: image)
            .resizable()
            .interpolation(.high)
            .frame(width: maxWidth, height: maxWidth * aspect)
            .clipShape(RoundedRectangle(cornerRadius: chrome ? 12 : 0, style: .continuous))
            .shadow(color: .black.opacity(chrome ? 0.35 : 0.0), radius: 30, y: 18)
    }
}

/// 가짜 Mac 화면 (메뉴 막대 + 배경)
private struct FakeDesktop<Content: View>: View {
    var menuIcons: [String] = ["wifi", "battery.75percent", "magnifyingglass", "switch.2"]
    @ViewBuilder let content: Content

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(red: 0.18, green: 0.2, blue: 0.45), Color(red: 0.55, green: 0.32, blue: 0.62)],
                           startPoint: .top, endPoint: .bottom)
            content.padding(.top, 30)
            HStack(spacing: 18) {
                Image(systemName: "apple.logo").font(.system(size: 15, weight: .semibold))
                Text(verbatim: "Finder").font(.system(size: 13, weight: .bold))
                Text(verbatim: "File").font(.system(size: 13))
                Text(verbatim: "Edit").font(.system(size: 13))
                Text(verbatim: "View").font(.system(size: 13))
                Spacer()
                ForEach(menuIcons, id: \.self) { Image(systemName: $0).font(.system(size: 13)) }
                Text(verbatim: "Tue 9:41 AM").font(.system(size: 13))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(height: 30)
            .background(.black.opacity(0.25))
            // 노치
            UnevenRoundedRectangle(bottomLeadingRadius: 12, bottomTrailingRadius: 12)
                .fill(.black)
                .frame(width: 200, height: 30)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.black.opacity(0.5), lineWidth: 10))
        .shadow(color: .black.opacity(0.35), radius: 30, y: 18)
    }
}

private struct SampleWindow: View {
    let title: String
    let tint: Color
    var lines = 7

    var body: some View {
        WindowChrome(title: title, hugsContent: false) {
            VStack(alignment: .leading, spacing: 12) {
                RoundedRectangle(cornerRadius: 6).fill(tint.opacity(0.55)).frame(height: 70)
                ForEach(0..<lines, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.08))
                        .frame(maxWidth: i % 3 == 2 ? 220 : .infinity).frame(height: 12)
                }
                Spacer(minLength: 0)
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.white)
        }
    }
}

private struct KeyCaps: View {
    let keys: [String]
    var size: CGFloat = 44

    var body: some View {
        HStack(spacing: 8) {
            ForEach(keys, id: \.self) { key in
                Text(verbatim: key)
                    .font(.system(size: size * 0.45, weight: .semibold, design: .rounded))
                    .foregroundStyle(.black.opacity(0.8))
                    .frame(minWidth: size, minHeight: size)
                    .padding(.horizontal, key.count > 1 ? 8 : 0)
                    .background(
                        RoundedRectangle(cornerRadius: size * 0.2, style: .continuous)
                            .fill(.white)
                            .shadow(color: .black.opacity(0.25), radius: 0, y: 3)
                    )
            }
        }
    }
}

// MARK: 창 정렬

private struct SnapIllustration: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            FakeDesktop {
                HStack(spacing: 8) {
                    SampleWindow(title: "Notes", tint: .yellow)
                    SampleWindow(title: "Safari", tint: .blue)
                }
                .padding(8)
            }
            .frame(width: 1360, height: 820)
            HStack(spacing: 28) {
                VStack(spacing: 8) { KeyCaps(keys: ["⌃", "⌥", "←"]) }
                Image(systemName: "rectangle.lefthalf.filled").font(.system(size: 40)).foregroundStyle(.white)
                Divider().frame(height: 50).overlay(.white.opacity(0.4))
                KeyCaps(keys: ["⌃", "⌥", "→"])
                Image(systemName: "rectangle.righthalf.filled").font(.system(size: 40)).foregroundStyle(.white)
            }
            .padding(.horizontal, 30)
            .padding(.vertical, 18)
            .background(.black.opacity(0.55), in: Capsule())
            .offset(y: -40)
        }
        .offset(y: 30)
    }
}

private struct LayoutGrid: View {
    private struct Tile: Identifiable {
        let id = UUID()
        let rect: CGRect   // 0…1
        let keys: [String]
    }

    private let tiles: [Tile] = [
        Tile(rect: CGRect(x: 0, y: 0, width: 0.5, height: 1), keys: ["⌃", "⌥", "←"]),
        Tile(rect: CGRect(x: 0.5, y: 0, width: 0.5, height: 1), keys: ["⌃", "⌥", "→"]),
        Tile(rect: CGRect(x: 0, y: 0, width: 1, height: 0.5), keys: ["⌃", "⌥", "↑"]),
        Tile(rect: CGRect(x: 0, y: 0, width: 1, height: 1), keys: ["⌃", "⌥", "↩"]),
        Tile(rect: CGRect(x: 0, y: 0, width: 0.5, height: 0.5), keys: ["⌃", "⌥", "U"]),
        Tile(rect: CGRect(x: 0.5, y: 0.5, width: 0.5, height: 0.5), keys: ["⌃", "⌥", "K"]),
        Tile(rect: CGRect(x: 0, y: 0, width: 1.0 / 3, height: 1), keys: ["⌃", "⌥", "D"]),
        Tile(rect: CGRect(x: 1.0 / 3, y: 0, width: 2.0 / 3, height: 1), keys: ["⌃", "⌥", "T"]),
    ]

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(320), spacing: 36), count: 4), spacing: 40) {
            ForEach(tiles) { tile in
                VStack(spacing: 16) {
                    GeometryReader { geo in
                        ZStack(alignment: .topLeading) {
                            RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.18))
                            RoundedRectangle(cornerRadius: 8)
                                .fill(.white)
                                .frame(width: geo.size.width * tile.rect.width - 10, height: geo.size.height * tile.rect.height - 10)
                                .offset(x: geo.size.width * tile.rect.minX + 5, y: geo.size.height * tile.rect.minY + 5)
                                .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
                        }
                    }
                    .frame(width: 320, height: 200)
                    KeyCaps(keys: tile.keys, size: 40)
                }
            }
        }
    }
}

// MARK: 메뉴 막대

private struct MenuBarIllustration: View {
    private let many = ["cloud.fill", "bolt.horizontal.circle", "music.note", "message.fill", "paperplane.fill", "lock.shield",
                        "timer", "drop.fill", "gamecontroller.fill", "camera.fill", "keyboard", "wifi", "battery.75percent"]

    var body: some View {
        VStack(spacing: 60) {
            bar(icons: many, collapsed: false)
            Image(systemName: "arrow.down").font(.system(size: 54, weight: .bold)).foregroundStyle(.white)
            bar(icons: ["wifi", "battery.75percent"], collapsed: true)
        }
    }

    private func bar(icons: [String], collapsed: Bool) -> some View {
        HStack(spacing: 22) {
            Image(systemName: "apple.logo").font(.system(size: 22, weight: .semibold))
            Text(verbatim: "Safari").font(.system(size: 20, weight: .bold))
            Text(verbatim: "File").font(.system(size: 20))
            Text(verbatim: "Edit").font(.system(size: 20))
            Spacer()
            if collapsed {
                Image(systemName: "chevron.left").font(.system(size: 20, weight: .bold))
                    .padding(8).background(.white.opacity(0.25), in: RoundedRectangle(cornerRadius: 6))
            } else {
                Image(systemName: "chevron.right").font(.system(size: 20, weight: .bold))
                Text(verbatim: "|").font(.system(size: 22)).opacity(0.6)
            }
            ForEach(icons, id: \.self) { Image(systemName: $0).font(.system(size: 21)) }
            Image(systemName: "wand.and.stars").font(.system(size: 21, weight: .semibold))
            Text(verbatim: "9:41").font(.system(size: 20, weight: .medium))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 26)
        .frame(width: 1400, height: 64)
        .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.3), radius: 20, y: 10)
    }
}

// MARK: 캡처

private struct DesktopWith: View {
    let corner: NSImage

    var body: some View {
        FakeDesktop {
            ZStack(alignment: .bottomLeading) {
                SampleWindow(title: "Keynote", tint: .orange, lines: 9)
                    .padding(.horizontal, 160).padding(.top, 60).padding(.bottom, 120)
                let width: CGFloat = 300
                Image(nsImage: corner)
                    .resizable()
                    .frame(width: width, height: width * corner.size.height / max(corner.size.width, 1))
                    .padding(28)
            }
        }
        .frame(width: 1360, height: 840)
    }
}

// MARK: 매직

private struct MagicIllustration: View {
    var body: some View {
        HStack(spacing: 50) {
            VStack(spacing: 36) {
                badge("hands.clap.fill", "👏👏")
                badge("iphone.radiowaves.left.and.right", nil)
            }
            Image(systemName: "arrow.right").font(.system(size: 60, weight: .bold)).foregroundStyle(.white)
            FakeDesktop {
                HStack(spacing: 8) {
                    SampleWindow(title: "ChatGPT", tint: .green)
                    VStack(spacing: 8) {
                        SampleWindow(title: "Codex", tint: .gray, lines: 3)
                        SampleWindow(title: "VS Code", tint: .blue, lines: 3)
                    }
                }
                .padding(8)
            }
            .frame(width: 980, height: 640)
        }
    }

    private func badge(_ symbol: String, _ text: String?) -> some View {
        VStack(spacing: 10) {
            Image(systemName: symbol).font(.system(size: 76)).foregroundStyle(.white)
            if let text { Text(verbatim: text).font(.system(size: 34)) }
        }
        .frame(width: 220, height: 220)
        .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 36, style: .continuous))
    }
}

/// 박수·손 제스처 → 정해 둔 앱이 제자리에
private struct WorkspaceIllustration: View {
    var body: some View {
        HStack(spacing: 50) {
            VStack(spacing: 36) {
                badge("hands.clap.fill", "×2")
                badge("hand.raised.fingers.spread.fill", nil)
            }
            Image(systemName: "arrow.right").font(.system(size: 60, weight: .bold)).foregroundStyle(.white)
            FakeDesktop {
                HStack(spacing: 8) {
                    SampleWindow(title: "Safari", tint: .blue)
                    VStack(spacing: 8) {
                        SampleWindow(title: "Notes", tint: .yellow, lines: 3)
                        SampleWindow(title: "Calendar", tint: .red, lines: 3)
                    }
                }
                .padding(8)
            }
            .frame(width: 980, height: 640)
        }
    }

    private func badge(_ symbol: String, _ text: String?) -> some View {
        VStack(spacing: 10) {
            Image(systemName: symbol).font(.system(size: 76)).foregroundStyle(.white)
            if let text { Text(verbatim: text).font(.system(size: 34, weight: .bold)).foregroundStyle(.white) }
        }
        .frame(width: 220, height: 220)
        .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 36, style: .continuous))
    }
}

/// iPhone이 가까이 오면 잠든 화면이 켜진다
private struct ProximityIllustration: View {
    var body: some View {
        HStack(spacing: 50) {
            VStack(spacing: 14) {
                Image(systemName: "iphone.radiowaves.left.and.right").font(.system(size: 110)).foregroundStyle(.white)
                Text(verbatim: "iPhone").font(.system(size: 30, weight: .semibold)).foregroundStyle(.white)
            }
            .frame(width: 260, height: 260)
            .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 40, style: .continuous))
            Image(systemName: "arrow.right").font(.system(size: 60, weight: .bold)).foregroundStyle(.white)
            VStack(spacing: 24) {
                // 잠든 화면
                screen(asleep: true).frame(width: 420, height: 270)
                Image(systemName: "arrow.down").font(.system(size: 36, weight: .bold)).foregroundStyle(.white)
                // 깨어난 화면
                screen(asleep: false).frame(width: 640, height: 410)
            }
        }
    }

    @ViewBuilder private func screen(asleep: Bool) -> some View {
        if asleep {
            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.black)
                .overlay(Image(systemName: "moon.zzz.fill").font(.system(size: 54)).foregroundStyle(.white.opacity(0.35)))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.black.opacity(0.5), lineWidth: 8))
                .shadow(color: .black.opacity(0.35), radius: 24, y: 14)
        } else {
            FakeDesktop(menuIcons: ["battery.75percent", "switch.2"]) {
                VStack(spacing: 6) {
                    Text(verbatim: "9:41").font(.system(size: 96, weight: .bold, design: .rounded))
                    Text(verbatim: "Tuesday, December 23").font(.system(size: 24, weight: .medium))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

// MARK: 압축

private struct CompressWindowArt: View {
    let window: NSImage
    let busy: NSImage?

    var body: some View {
        HStack(alignment: .center, spacing: 60) {
            VStack(spacing: 18) {
                fileIcon("folder.fill", "Project 2026", .blue)
                Image(systemName: "arrow.down").font(.system(size: 40, weight: .bold)).foregroundStyle(.white)
                fileIcon("doc.zipper", "Project 2026.zip", .gray)
            }
            WindowChrome(title: "Compress") {
                Image(nsImage: window).resizable().frame(width: 380 * 1.9, height: 300 * 1.9)
            }
        }
    }

    private func fileIcon(_ symbol: String, _ name: String, _ tint: Color) -> some View {
        VStack(spacing: 10) {
            Image(systemName: symbol).font(.system(size: 90)).foregroundStyle(tint == .gray ? .white : tint.opacity(0.9))
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
            Text(verbatim: name).font(.system(size: 22, weight: .semibold)).foregroundStyle(.white)
        }
    }
}

private struct NamesIllustration: View {
    private let before = ["∫∏∞Ìº≠", "1∫–±‚ Ω«¿˚.xlsx", "é\u{00A0}ê^.jpg", "¿–æÓ¡÷ººø‰.txt"]
    private let after = ["보고서", "1분기 실적.xlsx", "写真.jpg", "읽어주세요.txt"]

    var body: some View {
        HStack(spacing: 40) {
            list(before, ok: false)
            Image(systemName: "arrow.right").font(.system(size: 60, weight: .bold)).foregroundStyle(.white)
            list(after, ok: true)
        }
    }

    private func list(_ names: [String], ok: Bool) -> some View {
        WindowChrome(title: ok ? "Magic Notch" : "Archive Utility") {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(names.enumerated()), id: \.offset) { index, name in
                    HStack(spacing: 14) {
                        Image(systemName: index == 0 ? "folder.fill" : "doc.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(index == 0 ? Color.blue : Color.gray)
                            .frame(width: 36)
                        Text(verbatim: name).font(.system(size: 28, weight: .medium)).foregroundStyle(.black.opacity(0.85))
                        Spacer()
                    }
                    .padding(.horizontal, 22)
                    .frame(height: 74)
                    .background(index % 2 == 1 ? Color.black.opacity(0.035) : .clear)
                }
                HStack {
                    Spacer()
                    Image(systemName: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.system(size: 54))
                        .foregroundStyle(ok ? .green : .red)
                    Spacer()
                }
                .padding(.vertical, 26)
            }
            .frame(width: 560)
            .background(Color.white)
        }
    }
}
#endif
