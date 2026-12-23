import AppKit
import MagicNotchKit
import SwiftUI
import SystemMonitorCore

/// 시스템 모니터 플러그인: CPU·GPU·메모리·네트워크·디스크 사용량과 CPU를 많이 쓰는 앱을 노치에서 본다
@objc(SystemMonitorPlugin)
final class SystemMonitorPlugin: NSObject, MagicNotchPlugin, PluginNotchPanels {
    static let panelID = "systemmonitor"

    let settings = MonitorSettings()
    let model: MonitorModel
    private weak var host: (any PluginHost)?
    /// 앱에 맡긴 단축키 (설정 → 단축키에서 바꾼다. 처음에는 없음)
    private lazy var shortcuts = PluginShortcuts(host: host)
    private var running = false

    init(host: any PluginHost) {
        self.host = host
        model = MonitorModel(settings: settings)
        super.init()
        settings.onChange = { [weak self] in
            guard let self else { return }
            model.reschedule()
            applyLiveMode()
        }
        model.onSample = { [weak self] in self?.updateLiveActivity() }
    }

    func start() {
        running = true
        applyLiveMode()
        shortcuts.register(PluginShortcut(id: "systemmonitor.open", title: L("시스템 모니터 열기"), defaultCombo: nil)) { [weak self] in self?.openPanel() }
    }

    func stop() {
        running = false
        shortcuts.unregisterAll()
        model.stop()
        host?.setLiveActivity(nil, id: Self.panelID)
    }

    private func applyLiveMode() {
        model.setLiveNeeded(running && settings.liveMode != .off)
        updateLiveActivity()
    }

    private func updateLiveActivity() {
        guard running, settings.liveMode != .off else {
            host?.setLiveActivity(nil, id: Self.panelID)
            return
        }
        let activity: PluginLiveActivity? = switch settings.liveMode {
        case .off: nil
        case .cpu:
            model.cpu.last.map { value in
                PluginLiveActivity(symbol: "cpu", tint: value > 0.8 ? .red : value > 0.5 ? .yellow : .green,
                                   text: "\(Int((value * 100).rounded()))%", progress: value, panelID: Self.panelID)
            }
        case .memory:
            model.memory.last.map { value in
                PluginLiveActivity(symbol: "memorychip", tint: model.memoryPressure >= 4 ? .red : model.memoryPressure >= 2 ? .yellow : .green,
                                   text: "\(Int((value * 100).rounded()))%", progress: value, panelID: Self.panelID)
            }
        case .network:
            model.networkIn.last.map { value in
                PluginLiveActivity(symbol: "arrow.down.circle", tint: .blue,
                                   text: MonitorMath.rateText(value), panelID: Self.panelID)
            }
        }
        host?.setLiveActivity(activity, id: Self.panelID)
    }

    // MARK: 노치 화면

    var notchPanels: [PluginNotchPanel] {
        [PluginNotchPanel(id: Self.panelID, title: L("시스템 모니터"), symbol: "gauge.with.dots.needle.50percent") { [model] _ in
            AnyView(MonitorPanelView(model: model))
        }]
    }

    // MARK: 설정·메뉴

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "systemmonitor", title: L("시스템 모니터"), symbol: "gauge.with.dots.needle.50percent") { [settings] in
            AnyView(MonitorSettingsView(settings: settings))
        }]
    }

    func menuItems() -> [NSMenuItem] {
        let item = NSMenuItem(title: L("시스템 모니터 열기"), action: #selector(openPanel), keyEquivalent: "")
        item.target = self
        item.image = NSImage(systemSymbolName: "gauge.with.dots.needle.50percent", accessibilityDescription: nil)
        shortcuts.apply("systemmonitor.open", to: item)
        return [item]
    }

    @objc private func openPanel() { host?.toggleNotchPanel(id: Self.panelID) }
}

struct MonitorSettingsView: View {
    @Bindable var settings: MonitorSettings

    var body: some View {
        Form {
            Section {
                Picker(L("재는 간격"), selection: $settings.interval) {
                    Text(L("1초")).tag(1.0)
                    Text(L("2초")).tag(2.0)
                    Text(L("5초")).tag(5.0)
                }
                Toggle(L("CPU를 많이 쓰는 앱 보이기"), isOn: $settings.showProcesses)
            } header: {
                Text(L("노치 화면"))
            } footer: {
                Text(L("노치에서 이 화면을 보고 있을 때만 잽니다. 다른 사용자나 시스템 프로세스는 목록에 나오지 않을 수 있습니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Picker(L("접힌 노치 옆에 표시"), selection: $settings.liveMode) {
                    Text(L("표시 안 함")).tag(MonitorLiveMode.off)
                    Text(verbatim: "CPU").tag(MonitorLiveMode.cpu)
                    Text(L("메모리")).tag(MonitorLiveMode.memory)
                    Text(L("내려받기 속도")).tag(MonitorLiveMode.network)
                }
            } header: {
                Text(L("표시"))
            } footer: {
                Text(L("켜면 2초마다 재서 접힌 노치 옆에 보입니다. 음악 재생 표시보다 앞에 보입니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section(L("사용법")) {
                Label(L("노치를 펼치고 위쪽 막대의 계기판 버튼을 누릅니다."), systemImage: "1.circle")
                Label(L("CPU·GPU·메모리·네트워크는 최근 1분 그래프와 함께 보입니다."), systemImage: "2.circle")
                Label(L("디스크 여유 공간, 읽기·쓰기 속도, 스왑, 메모리 압박도 함께 봅니다."), systemImage: "3.circle")
                Label(L("값 칸에 마우스를 올리고 핀을 누르면 그 값이 접힌 노치 옆에 보입니다."), systemImage: "4.circle")
            }
        }
        .formStyle(.grouped)
    }
}
