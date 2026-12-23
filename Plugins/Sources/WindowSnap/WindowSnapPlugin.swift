import AppKit
import MagicNotchKit
import Observation
import SwiftUI
import WindowSnapCore

/// 창 정렬 설정 (UserDefaults 키는 앱에 있던 때와 같다)
@MainActor
@Observable
final class WindowSnapSettings {
    var shortcutsEnabled: Bool { didSet { save(shortcutsEnabled, "windowShortcutsEnabled") } }
    var dragSnapEnabled: Bool { didSet { save(dragSnapEnabled, "windowSnapEnabled") } }

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["windowShortcutsEnabled": true, "windowSnapEnabled": true])
        shortcutsEnabled = defaults.bool(forKey: "windowShortcutsEnabled")
        dragSnapEnabled = defaults.bool(forKey: "windowSnapEnabled")
    }

    private func save(_ value: Bool, _ key: String) {
        defaults.set(value, forKey: key)
        onChange?()
    }
}

/// 창 정렬 플러그인 (Magnet 방식): ⌃⌥ 단축키, 메뉴, 화면 가장자리로 끌기
@objc(WindowSnapPlugin)
final class WindowSnapPlugin: NSObject, MagicNotchPlugin {
    private let host: any PluginHost
    private let settings = WindowSnapSettings()
    private let windows: WindowManager

    init(host: any PluginHost) {
        self.host = host
        windows = WindowManager(settings: settings)
        super.init()
        windows.onNeedsPermission = { [weak host] in host?.requestAccessibility() }
    }

    func start() { windows.start() }
    func stop() { windows.stop() }

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "windowsnap", title: L("창 정렬"), symbol: "rectangle.split.2x1") { [settings, windows, host] in
            AnyView(WindowSettingsView(settings: settings, windows: windows, host: host))
        }]
    }

    func menuItems() -> [NSMenuItem] {
        let item = NSMenuItem(title: L("창 정렬"), action: nil, keyEquivalent: "")
        item.image = NSImage(systemSymbolName: "rectangle.split.2x1", accessibilityDescription: nil)
        item.submenu = windows.makeMenu()
        return [item]
    }
}

/// 손쉬운 사용 권한 상태 줄
struct AccessibilityStatusRow: View {
    let host: any PluginHost
    let missingText: String
    @State private var trusted = AXIsProcessTrusted()

    var body: some View {
        HStack {
            Image(systemName: trusted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(trusted ? .green : .orange)
            Text(trusted ? L("손쉬운 사용 권한 있음") : missingText)
            Spacer()
            if !trusted {
                Button(L("권한 요청")) {
                    host.requestAccessibility()
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                        NSWorkspace.shared.open(url)
                    }
                }
            }
        }
        .font(.callout)
        .onReceive(Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()) { _ in
            trusted = AXIsProcessTrusted()
        }
    }
}

struct WindowSettingsView: View {
    @Bindable var settings: WindowSnapSettings
    let windows: WindowManager
    let host: any PluginHost

    var body: some View {
        Form {
            Section {
                Toggle(L("키보드 단축키로 창 정렬"), isOn: $settings.shortcutsEnabled)
                Toggle(L("창을 화면 가장자리로 끌어 정렬"), isOn: $settings.dragSnapEnabled)
                AccessibilityStatusRow(host: host, missingText: L("다른 앱의 창을 옮기려면 손쉬운 사용 권한이 필요합니다"))
                if let other = windows.conflictingApp {
                    Label(L("\(other)이(가) 실행 중입니다. 단축키와 끌어서 정렬이 겹칠 수 있으니 하나만 쓰세요."),
                          systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .font(.callout)
                }
            } footer: {
                Text(L("왼쪽·오른쪽 가장자리는 절반, 위는 최대화, 모서리는 4분의 1, 아래 가장자리는 3분의 1로 맞춥니다. 메뉴 막대의 마법봉을 오른쪽 클릭 → 창 정렬에서도 고를 수 있습니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            ForEach(WindowAction.Group.allCases, id: \.self) { group in
                Section(group.title) {
                    ForEach(WindowAction.actions(in: group), id: \.self) { action in
                        HStack(spacing: 10) {
                            Image(nsImage: action.icon(size: 15))
                                .foregroundStyle(.secondary)
                            Text(action.title)
                            Spacer()
                            if windows.failedShortcuts.contains(action) {
                                Text(L("등록 실패"))
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                            }
                            Text(verbatim: action.shortcut.display)
                                .font(.callout.monospaced())
                                .foregroundStyle(settings.shortcutsEnabled ? .primary : .tertiary)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}
