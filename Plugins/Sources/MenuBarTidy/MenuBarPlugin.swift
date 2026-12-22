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

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["menuBarAutoHideSeconds": 10])
        autoHideSeconds = defaults.integer(forKey: "menuBarAutoHideSeconds")
    }
}

/// 메뉴 막대 아이콘 숨기기 플러그인 (Hidden Bar 방식)
@objc(MenuBarTidyPlugin)
final class MenuBarTidyPlugin: NSObject, MagicNotchPlugin {
    private let settings = MenuBarSettings()
    private let hider: MenuBarHider

    init(host: any PluginHost) {
        hider = MenuBarHider(settings: settings)
        super.init()
        hider.onInvalidPosition = { [weak host] in
            host?.showPeek(symbol: "arrow.left.and.right", tint: .orange, text: L("구분선을 화살표 왼쪽에 두세요"))
        }
    }

    func start() { hider.start() }
    func stop() { hider.stop() }

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "menubartidy", title: L("메뉴 막대"), symbol: "menubar.rectangle") { [settings, hider] in
            AnyView(MenuBarSettingsView(settings: settings, menuBar: hider))
        }]
    }
}

struct MenuBarSettingsView: View {
    @Bindable var settings: MenuBarSettings
    let menuBar: MenuBarHider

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

            Section(L("사용법")) {
                Label(L("메뉴 막대의 마법봉 왼쪽에 화살표와 구분선(|)이 있습니다."), systemImage: "1.circle")
                Label(L("⌘를 누른 채 숨길 아이콘을 구분선 왼쪽으로 끌어 둡니다."), systemImage: "2.circle")
                Label(L("화살표를 누르면 구분선 왼쪽 아이콘이 숨겨지고, 다시 누르면 보입니다."), systemImage: "3.circle")
                Label(L("아이콘을 끌어 옮기는 동안에는 노치가 펼쳐지지 않습니다."), systemImage: "info.circle")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
