import AppKit
import MagicNotchKit
import Observation
import SwiftUI

/// 메뉴 막대 정리 설정
@MainActor
@Observable
final class MenuBarSettings {
    /// 펼친 뒤 다시 숨기기까지 (초). 0이면 자동으로 숨기지 않는다.
    var autoHideSeconds: Int {
        didSet {
            defaults.set(autoHideSeconds, forKey: "menuBarAutoHideSeconds")
            onChange?()
        }
    }

    /// 숨길 앱 (번들 ID). macOS 27 방식에서 쓴다.
    private(set) var hiddenApps: Set<String>

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["menuBarAutoHideSeconds": 10])
        autoHideSeconds = defaults.integer(forKey: "menuBarAutoHideSeconds")
        hiddenApps = Set(defaults.stringArray(forKey: "menuBarHiddenApps") ?? [])
    }

    func setHidden(_ hidden: Bool, bundleID: String) {
        var apps = hiddenApps
        if hidden { apps.insert(bundleID) } else { apps.remove(bundleID) }
        save(apps)
    }

    /// 아이콘 위치로 정한 값(숨김 true, 보임 false)을 반영한다
    func updateHiddenApps(_ choices: [String: Bool]) {
        guard !choices.isEmpty else { return }
        var apps = hiddenApps
        for (bundleID, hidden) in choices {
            if hidden { apps.insert(bundleID) } else { apps.remove(bundleID) }
        }
        save(apps)
    }

    private func save(_ apps: Set<String>) {
        guard apps != hiddenApps else { return }
        hiddenApps = apps
        defaults.set(apps.sorted(), forKey: "menuBarHiddenApps")
    }
}

/// 메뉴 막대 아이콘 숨기기 플러그인 (Hidden Bar 방식)
@objc(MenuBarTidyPlugin)
final class MenuBarTidyPlugin: NSObject, MagicNotchPlugin {
    private let host: any PluginHost
    /// 앱에 맡긴 단축키 (설정 → 단축키에서 바꾼다. 처음에는 없음)
    private lazy var shortcuts = PluginShortcuts(host: host)
    private let settings = MenuBarSettings()
    private let hider: MenuBarHider

    init(host: any PluginHost) {
        self.host = host
        hider = MenuBarHider(settings: settings)
        super.init()
        hider.onNotice = { [weak host] symbol, tint, text in
            host?.showPeek(symbol: symbol, tint: Color(nsColor: tint), text: text)
        }
        hider.onNeedsAccessibility = { [weak host] in
            host?.requestAccessibility()      // 노치에 "손쉬운 사용 권한 필요"
            AccessibilityRequest.request()    // 요청 창, 안 뜨면 시스템 설정
        }
        hider.isAccessibilityTrusted = { [weak host] in host?.isAccessibilityTrusted ?? AXIsProcessTrusted() }
    }

    func start() {
        hider.start()
        shortcuts.register(PluginShortcut(id: "menubartidy.toggle", title: L("숨긴 아이콘 보이기·숨기기"), defaultCombo: nil)) { [weak self] in
            self?.hider.toggle()
        }
    }

    func stop() {
        shortcuts.unregisterAll()
        hider.stop()
    }

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "menubartidy", title: L("메뉴 막대"), symbol: "menubar.rectangle") { [settings, hider, host] in
            AnyView(MenuBarSettingsView(settings: settings, menuBar: hider, host: host))
        }]
    }
}

struct MenuBarSettingsView: View {
    @Bindable var settings: MenuBarSettings
    let menuBar: MenuBarHider
    let host: any PluginHost

    @State private var appsWithIcons: [String] = []
    @State private var trusted = AXIsProcessTrusted()
    @State private var loading = false

    private let autoHideChoices = [0, 5, 10, 15, 30, 60]

    var body: some View {
        Form {
            Section {
                Picker(L("자동으로 다시 숨기기"), selection: $settings.autoHideSeconds) {
                    ForEach(autoHideChoices, id: \.self) { seconds in
                        if seconds == 0 {
                            Text(L("안 함")).tag(0)
                        } else {
                            Text(L("\(seconds)초 뒤")).tag(seconds)
                        }
                    }
                }
                HStack {
                    Text(menuBar.isCollapsed ? L("지금 숨겨져 있습니다") : L("지금 보이고 있습니다"))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(menuBar.isCollapsed ? L("보이기") : L("숨기기")) {
                        if menuBar.isCollapsed { menuBar.expand() } else { menuBar.collapse() }
                    }
                }
            } footer: {
                Text(L("자동으로 숨기기 전에 포인터가 메뉴 막대에 있으면 조금 더 기다립니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            if menuBar.usesNativeHiding {
                hiddenAppsSection
            }

            Section(L("사용법")) {
                if menuBar.usesNativeHiding {
                    Label(L("메뉴 막대의 마법봉 왼쪽에 화살표가 있습니다."), systemImage: "1.circle")
                    Label(L("⌘를 누른 채 숨길 아이콘을 화살표 왼쪽으로 끌어 두거나, 위 목록에서 켭니다."), systemImage: "2.circle")
                    Label(L("화살표를 누르면 그 아이콘들이 사라지고, 다시 누르면 돌아옵니다."), systemImage: "3.circle")
                    Label(L("메뉴 막대가 꽉 차면 macOS가 넘치는 아이콘을 « 버튼 안에 넣습니다. 화살표가 보이지 않으면 «를 눌러 보세요."),
                          systemImage: "info.circle")
                        .foregroundStyle(.secondary)
                } else {
                    Label(L("메뉴 막대의 마법봉 왼쪽에 화살표와 구분선(|)이 있습니다."), systemImage: "1.circle")
                    Label(L("⌘를 누른 채 숨길 아이콘을 구분선 왼쪽으로 끌어 둡니다."), systemImage: "2.circle")
                    Label(L("화살표를 누르면 구분선 왼쪽 아이콘이 숨겨지고, 다시 누르면 보입니다."), systemImage: "3.circle")
                }
                Label(L("아이콘을 끌어 옮기는 동안에는 노치가 펼쳐지지 않습니다."), systemImage: "info.circle")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .task {
            await reload()
            // 권한을 허용하면 이 화면을 다시 열지 않아도 목록이 나오도록 1초마다 확인한다
            while !trusted, !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if host.isAccessibilityTrusted { await reload() }
            }
        }
    }

    /// 숨길 앱 목록 (macOS 27)
    @ViewBuilder private var hiddenAppsSection: some View {
        Section {
            if !trusted {
                HStack {
                    Image(systemName: "hand.raised.fill").foregroundStyle(.orange)
                    Text(L("앱 목록을 보려면 손쉬운 사용 권한이 필요합니다"))
                    Spacer()
                    Button(L("권한 허용")) {
                        AccessibilityRequest.request()
                    }
                }
                .font(.callout)
                Text(L("시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용에서 Magic Notch를 켜 주세요. 이미 켜져 있는데도 이 안내가 보이면, 목록에서 Magic Notch를 지운 뒤(−) 다시 켜 주세요."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            let rows = listedApps
            // 권한이 없으면 목록을 읽지 못한 것이라 "앱이 없다"고 말하지 않는다
            if rows.isEmpty && (trusted || loading) {
                Text(loading ? L("불러오는 중…") : L("메뉴 막대에 아이콘이 있는 앱이 없습니다"))
                    .foregroundStyle(.secondary)
            }
            ForEach(rows, id: \.self) { bundleID in
                Toggle(isOn: Binding(
                    get: { settings.hiddenApps.contains(bundleID) },
                    set: { hidden in
                        settings.setHidden(hidden, bundleID: bundleID)
                        menuBar.applyHiddenAppChanges()
                    }
                )) {
                    HStack(spacing: 8) {
                        Image(nsImage: AppInfo.icon(bundleID)).resizable().frame(width: 18, height: 18)
                        Text(AppInfo.name(bundleID))
                        if !appsWithIcons.contains(bundleID) {
                            Text(L("실행 중 아님")).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        } header: {
            HStack {
                Text(L("숨길 앱"))
                Spacer()
                Button {
                    Task { await reload() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .help(L("새로 고침"))
                .disabled(loading)
            }
        } footer: {
            Text(L("켠 앱의 아이콘은 화살표를 누르면 사라집니다. ⌘를 누른 채 아이콘을 화살표 왼쪽으로 끌어 두어도 여기에 켜집니다."))
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    /// 아이콘이 있는 앱 + 실행 중이 아니어도 숨기기로 해 둔 앱
    private var listedApps: [String] {
        appsWithIcons + settings.hiddenApps.subtracting(appsWithIcons).sorted { AppInfo.name($0) < AppInfo.name($1) }
    }

    private func reload() async {
        trusted = host.isAccessibilityTrusted
        guard trusted else { return }
        loading = true
        let apps = MenuBarHider.runningApps()
        let own = Bundle.main.bundleIdentifier ?? ""
        let found = await Task.detached(priority: .userInitiated) {
            MenuBarInventory.appsWithIcons(MenuBarInventory.read(apps: apps), ownBundle: own)
        }.value
        appsWithIcons = found
        loading = false
    }
}

/// 앱 이름·아이콘
@MainActor
enum AppInfo {
    private static var names: [String: String] = [:]
    private static var icons: [String: NSImage] = [:]

    static func name(_ bundleID: String) -> String {
        if let cached = names[bundleID] { return cached }
        var name = bundleID
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
        }
        names[bundleID] = name
        return name
    }

    static func icon(_ bundleID: String) -> NSImage {
        if let cached = icons[bundleID] { return cached }
        let icon: NSImage
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            icon = NSWorkspace.shared.icon(forFile: url.path)
        } else {
            icon = NSImage(systemSymbolName: "app.dashed", accessibilityDescription: nil) ?? NSImage()
        }
        icon.size = NSSize(width: 18, height: 18)
        icons[bundleID] = icon
        return icon
    }
}
