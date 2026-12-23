import AppKit
import KeepAwakeCore
import MagicNotchKit
import SwiftUI

/// 잠자기 방지 플러그인 (Amphetamine 방식): 끌 때까지·정한 시간 동안·특정 앱이 실행 중일 때 Mac이 잠들지 않게 한다
@objc(KeepAwakePlugin)
final class KeepAwakePlugin: NSObject, MagicNotchPlugin, PluginNotchPanels {
    static let panelID = "keepawake"

    let settings = KeepAwakeSettings()
    let model: KeepAwakeModel
    private weak var host: (any PluginHost)?
    /// 앱에 맡긴 단축키 (설정 → 단축키에서 바꾼다. 처음에는 없음)
    private lazy var shortcuts = PluginShortcuts(host: host)

    init(host: any PluginHost) {
        self.host = host
        model = KeepAwakeModel(settings: settings)
        super.init()
        settings.onChange = { [weak self] in
            self?.model.evaluate()
            self?.updateLiveActivity()
        }
        model.onReasonChange = { [weak self] in
            guard let self else { return }
            updateLiveActivity()
            self.host?.setNeedsMenuUpdate()
            if model.isActive { PluginEvent.post("keepawake.on") }
        }
        model.onBatteryRelease = { [weak self] level in
            self?.host?.showPeek(symbol: "battery.25percent", tint: .orange, text: L("배터리 \(level)% · 잠자기 방지 끔"))
        }
    }

    func start() {
        model.start()
        updateLiveActivity()
        shortcuts.register(PluginShortcut(id: "keepawake.toggle", title: L("잠자기 방지 켜기·끄기"), defaultCombo: nil)) { [weak self] in self?.model.toggle() }
    }

    func stop() {
        shortcuts.unregisterAll()
        model.stop()
        host?.setLiveActivity(nil, id: Self.panelID)
    }

    /// 접힌 노치 옆 표시: 시간을 정했으면 남은 시간, 아니면 설정에 따라 ∞·앱 이름
    private func updateLiveActivity() {
        host?.setLiveActivity(Self.liveActivity(reason: model.reason, start: model.manualStart, mode: settings.liveMode),
                              id: Self.panelID)
    }

    static func liveActivity(reason: KeepAwakeReason?, start: Date?, mode: KeepAwakeLiveMode) -> PluginLiveActivity? {
        guard let reason, mode != .off else { return nil }
        let symbol = "cup.and.heat.waves.fill"
        switch reason {
        case .manual(let until?):
            let from = min(start ?? Date(), until)
            return PluginLiveActivity(symbol: symbol, tint: .orange, timerInterval: from...until, countsDown: true, panelID: panelID)
        case .manual(nil):
            return mode == .always ? PluginLiveActivity(symbol: symbol, tint: .orange, text: "∞", panelID: panelID) : nil
        case .app(let trigger):
            return mode == .always ? PluginLiveActivity(symbol: symbol, tint: .orange, text: trigger.name, panelID: panelID) : nil
        }
    }

    // MARK: 노치 화면

    var notchPanels: [PluginNotchPanel] {
        [PluginNotchPanel(id: Self.panelID, title: L("잠자기 방지"), symbol: "cup.and.saucer") { [model] _ in
            AnyView(KeepAwakePanelView(model: model))
        }]
    }

    // MARK: 설정·메뉴

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "keepawake", title: L("잠자기 방지"), symbol: "cup.and.saucer") { [settings] in
            AnyView(KeepAwakeSettingsView(settings: settings))
        }]
    }

    func menuItems() -> [NSMenuItem] {
        let root = NSMenuItem(title: model.isActive ? L("잠자기 방지 (켜짐)") : L("잠자기 방지"), action: nil, keyEquivalent: "")
        root.image = NSImage(systemSymbolName: model.isActive ? "cup.and.heat.waves.fill" : "cup.and.saucer",
                             accessibilityDescription: nil)
        let menu = NSMenu()
        menu.autoenablesItems = false
        for minutes in KeepAwakeRules.presetMinutes {
            let item = NSMenuItem(title: keepAwakeDurationTitle(minutes), action: #selector(turnOn(_:)), keyEquivalent: "")
            item.tag = minutes
            item.target = self
            item.state = model.manualActive && model.manualMinutes == minutes ? .on : .off
            menu.addItem(item)
        }
        menu.addItem(.separator())
        let off = NSMenuItem(title: L("끄기"), action: #selector(turnOff), keyEquivalent: "")
        off.target = self
        off.isEnabled = model.manualActive
        menu.addItem(off)
        root.submenu = menu
        return [root]
    }

    @objc private func turnOn(_ sender: NSMenuItem) { model.turnOn(minutes: sender.tag) }
    @objc private func turnOff() { model.turnOff() }
}
