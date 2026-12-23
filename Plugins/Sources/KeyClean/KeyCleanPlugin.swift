import AppKit
import MagicNotchKit
import SwiftUI

/// 키보드 청소 플러그인: 키보드를 닦는 동안 키 입력을 막는다 (손쉬운 사용 권한 필요)
@objc(KeyCleanPlugin)
final class KeyCleanPlugin: NSObject, MagicNotchPlugin, PluginNotchPanels {
    static let panelID = "keyclean"

    let settings = KeyCleanSettings()
    let session: KeyCleanSession
    private weak var host: (any PluginHost)?
    /// 앱에 맡긴 단축키 (설정 → 단축키에서 바꾼다. 처음에는 없음)
    private lazy var shortcuts = PluginShortcuts(host: host)

    init(host: any PluginHost) {
        self.host = host
        session = KeyCleanSession(settings: settings)
        super.init()
        session.onChange = { [weak self] in
            guard let self else { return }
            self.host?.setNeedsMenuUpdate()
            if !session.isCleaning {
                PluginEvent.post("keyclean.finished")
                self.host?.showPeek(symbol: "keyboard", tint: .cyan, text: L("키보드 청소 끝"))
            }
        }
    }

    func start() {
        shortcuts.register(PluginShortcut(id: "keyclean.start", title: L("키보드 청소 시작"), defaultCombo: nil)) { [weak self] in self?.startFromSettings() }
    }

    func stop() {
        shortcuts.unregisterAll()
        session.stop()
    }

    // MARK: 노치 화면

    var notchPanels: [PluginNotchPanel] {
        [PluginNotchPanel(id: Self.panelID, title: L("키보드 청소"), symbol: "keyboard") { [weak self, session] context in
            AnyView(KeyCleanPanelView(
                session: session,
                isTrusted: { self?.host?.isAccessibilityTrusted ?? false },
                start: {
                    context.collapse()
                    guard let self, let host = self.host else { return }
                    if !host.isAccessibilityTrusted || !session.start() { host.requestAccessibility() }
                },
                requestPermission: { self?.host?.requestAccessibility() }))
        }]
    }

    // MARK: 설정·메뉴

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "keyclean", title: L("키보드 청소"), symbol: "keyboard") { [weak self, settings] in
            AnyView(KeyCleanSettingsView(settings: settings, isTrusted: { self?.host?.isAccessibilityTrusted ?? false },
                                         start: { self?.startFromSettings() },
                                         requestPermission: { self?.host?.requestAccessibility() }))
        }]
    }

    func menuItems() -> [NSMenuItem] {
        let item = NSMenuItem(title: L("키보드 청소 시작"), action: #selector(startFromMenu), keyEquivalent: "")
        item.target = self
        item.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: nil)
        shortcuts.apply("keyclean.start", to: item)
        return [item]
    }

    @objc private func startFromMenu() { startFromSettings() }

    private func startFromSettings() {
        guard let host else { return }
        if !host.isAccessibilityTrusted || !session.start() { host.requestAccessibility() }
    }
}

struct KeyCleanSettingsView: View {
    @Bindable var settings: KeyCleanSettings
    let isTrusted: () -> Bool
    let start: () -> Void
    let requestPermission: () -> Void
    @State private var trusted = true

    var body: some View {
        Form {
            Section {
                HStack {
                    Image(systemName: trusted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(trusted ? .green : .orange)
                    Text(trusted ? L("손쉬운 사용 권한 있음") : L("키 입력을 막으려면 손쉬운 사용 권한이 필요합니다"))
                    Spacer()
                    if trusted {
                        Button(L("지금 청소 시작"), action: start)
                    } else {
                        Button(L("권한 허용…"), action: requestPermission)
                    }
                }
            }

            Section {
                Picker(L("자동으로 끝내기"), selection: $settings.autoStopSeconds) {
                    ForEach(KeyCleanSettings.autoStopChoices, id: \.self) { seconds in
                        Text(verbatim: seconds == 0 ? L("직접 끝낼 때까지") : keyCleanChoiceTitle(seconds)).tag(seconds)
                    }
                }
                Picker(L("끝내기 버튼을 누르고 있는 시간"), selection: $settings.holdSeconds) {
                    ForEach([0.5, 1.0, 1.5, 2.0, 3.0], id: \.self) { seconds in
                        Text(verbatim: L("\(seconds.formatted(.number.precision(.fractionLength(0...1))))초")).tag(seconds)
                    }
                }
            } header: {
                Text(L("청소"))
            } footer: {
                Text(L("직접 끝낼 때까지로 두어도 15분이 지나면 저절로 끝납니다. 앱이 멈추면 macOS가 막기를 풀어 키보드가 다시 동작합니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section(L("사용법")) {
                Label(L("노치를 펼치고 위쪽 막대의 키보드 버튼을 누른 뒤 청소 시작을 누릅니다. 마법봉 메뉴에서도 시작할 수 있습니다."), systemImage: "1.circle")
                Label(L("화면이 어두워지면 키보드를 닦습니다. 키를 눌러도 아무 일도 일어나지 않습니다."), systemImage: "2.circle")
                Label(L("다 닦았으면 화면의 버튼을 트랙패드로 누르고 있습니다."), systemImage: "3.circle")
            }
        }
        .formStyle(.grouped)
        .onAppear { trusted = isTrusted() }
        .onReceive(Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()) { _ in trusted = isTrusted() }
    }
}
