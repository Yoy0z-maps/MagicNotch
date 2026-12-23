import AppKit
import BatteryCore
import MagicNotchKit
import SwiftUI

/// 배터리 플러그인: 배터리 상태(전력·온도·최대 용량·충전 한도)를 보고, 충전 목표·배터리 부족·온도 알림을 받는다.
/// 충전 자체는 바꾸지 않는다 (macOS 충전 한도는 시스템 설정에서).
@objc(BatteryPlugin)
final class BatteryPlugin: NSObject, MagicNotchPlugin, PluginNotchPanels {
    static let panelID = "battery"
    static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.Battery-Settings.extension")!

    let settings = BatterySettings()
    let model: BatteryModel
    private weak var host: (any PluginHost)?
    /// 앱에 맡긴 단축키 (설정 → 단축키에서 바꾼다. 처음에는 없음)
    private lazy var shortcuts = PluginShortcuts(host: host)
    private var running = false

    init(host: any PluginHost) {
        self.host = host
        model = BatteryModel(settings: settings)
        super.init()
        model.onAlert = { [weak self] in self?.show($0) }
        model.onChange = { [weak self] in self?.updateLiveActivity() }
        settings.onChange = { [weak self] in self?.updateLiveActivity() }
    }

    func start() {
        running = true
        model.start()
        updateLiveActivity()
        shortcuts.register(PluginShortcut(id: "battery.open", title: L("배터리 상태 열기"), defaultCombo: nil)) { [weak self] in self?.openPanel() }
    }

    func stop() {
        running = false
        shortcuts.unregisterAll()
        model.stop()
        host?.setLiveActivity(nil, id: Self.panelID)
    }

    private func show(_ alert: BatteryAlertState.Alert) {
        switch alert {
        case .reachedTarget(let level):
            host?.showPeek(symbol: "battery.100percent.bolt", tint: .green, text: L("배터리 \(level)% · 충전기를 빼도 좋아요"))
        case .low(let level):
            host?.showPeek(symbol: "battery.25percent", tint: .red, text: L("배터리 \(level)% · 충전이 필요해요"))
        case .hot(let temperature):
            host?.showPeek(symbol: "thermometer.high", tint: .orange, text: L("배터리 온도 \(settings.temperatureText(temperature))"))
        }
        if settings.playSound { NSSound(named: "Submarine")?.play() }
    }

    private func updateLiveActivity() {
        guard running, let status = model.status else {
            host?.setLiveActivity(nil, id: Self.panelID)
            return
        }
        let show = switch settings.liveMode {
        case .off: false
        case .charging: status.isCharging
        case .always: true
        }
        guard show else {
            host?.setLiveActivity(nil, id: Self.panelID)
            return
        }
        let symbol = status.isCharging ? "bolt.fill" : symbolFor(level: status.level)
        let tint: Color = status.isCharging || status.isPluggedIn ? .green : status.level <= 20 ? .red : .white
        host?.setLiveActivity(PluginLiveActivity(symbol: symbol, tint: tint, text: "\(status.level)%",
                                                 progress: Double(status.level) / 100, panelID: Self.panelID),
                              id: Self.panelID)
    }

    private func symbolFor(level: Int) -> String {
        switch level {
        case ..<13: "battery.0percent"
        case ..<38: "battery.25percent"
        case ..<63: "battery.50percent"
        case ..<88: "battery.75percent"
        default: "battery.100percent"
        }
    }

    @objc func openBatterySettings() {
        NSWorkspace.shared.open(Self.settingsURL)
    }

    // MARK: 노치 화면

    var notchPanels: [PluginNotchPanel] {
        [PluginNotchPanel(id: Self.panelID, title: L("배터리"), symbol: "battery.75percent") { [model] _ in
            AnyView(BatteryPanelView(model: model) { NSWorkspace.shared.open(BatteryPlugin.settingsURL) })
        }]
    }

    // MARK: 설정·메뉴

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "battery", title: L("배터리"), symbol: "battery.75percent") { [weak self, settings, model] in
            AnyView(BatterySettingsView(settings: settings, model: model) { self?.openBatterySettings() })
        }]
    }

    func menuItems() -> [NSMenuItem] {
        let item = NSMenuItem(title: L("배터리 상태 열기"), action: #selector(openPanel), keyEquivalent: "")
        item.target = self
        item.image = NSImage(systemSymbolName: "battery.75percent", accessibilityDescription: nil)
        shortcuts.apply("battery.open", to: item)
        return [item]
    }

    @objc private func openPanel() { host?.toggleNotchPanel(id: Self.panelID) }
}

struct BatterySettingsView: View {
    @Bindable var settings: BatterySettings
    let model: BatteryModel
    let openBatterySettings: () -> Void

    var body: some View {
        Form {
            Section {
                Picker(L("충전 목표 알림"), selection: $settings.targetLevel) {
                    Text(L("끔")).tag(0)
                    ForEach([70, 75, 80, 85, 90, 95, 100], id: \.self) { Text(verbatim: "\($0)%").tag($0) }
                }
                Picker(L("배터리 부족 알림"), selection: $settings.lowLevel) {
                    Text(L("끔")).tag(0)
                    ForEach([10, 15, 20, 25, 30], id: \.self) { Text(verbatim: "\($0)%").tag($0) }
                }
                Picker(L("온도 알림"), selection: $settings.hotTemperature) {
                    Text(L("끔")).tag(0)
                    ForEach([35, 38, 40, 45], id: \.self) { Text(verbatim: settings.temperatureText(Double($0))).tag($0) }
                }
                Toggle(L("알림 소리"), isOn: $settings.playSound)
            } header: {
                Text(L("알림"))
            } footer: {
                Text(L("충전 중 목표에 닿으면 노치에 알려 줍니다. 충전기를 빼면 목표 근처에 머물게 할 수 있습니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section(L("표시")) {
                Picker(L("접힌 노치 옆에 표시"), selection: $settings.liveMode) {
                    Text(L("충전 중일 때")).tag(BatteryLiveMode.charging)
                    Text(L("항상")).tag(BatteryLiveMode.always)
                    Text(L("표시 안 함")).tag(BatteryLiveMode.off)
                }
                Toggle(L("화씨(°F)로 표시"), isOn: $settings.useFahrenheit)
            }

            Section {
                LabeledContent(L("지금 충전 한도")) {
                    Text(verbatim: model.chargeLimit.map { "\($0)%" } ?? L("없음 (\(100)%)"))
                }
                Button(L("시스템 설정에서 충전 한도 바꾸기…"), action: openBatterySettings)
            } header: {
                Text(L("충전 한도"))
            } footer: {
                Text(L("Magic Notch는 충전을 직접 멈추거나 바꾸지 않습니다. macOS 26.4부터 시스템 설정 → 배터리 → 충전 옆 ⓘ에서 충전 한도를 \(80)~\(100)%로 정할 수 있고, 이 플러그인은 그 한도를 읽어 보여 줍니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
