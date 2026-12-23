import AppKit
import MagicNotchKit
import StopwatchCore
import SwiftUI

/// 스톱워치·포모도로·타이머 플러그인: 노치 안에서 시간을 재고, 흐르는 동안 접힌 노치 옆에 시간을 보인다
@objc(StopwatchPlugin)
final class StopwatchPlugin: NSObject, MagicNotchPlugin, PluginNotchPanels {
    static let panelID = "stopwatch"

    let settings = StopwatchSettings()
    let model: StopwatchModel
    private weak var host: (any PluginHost)?

    init(host: any PluginHost) {
        self.host = host
        model = StopwatchModel(settings: settings)
        super.init()
        settings.onChange = { [weak self] in
            self?.model.settingsChanged()
        }
        model.onChange = { [weak self] in
            self?.updateLiveActivity()
            self?.host?.setNeedsMenuUpdate()
        }
        model.onFinish = { [weak self] symbol, text in
            guard let self else { return }
            if settings.playSound { NSSound(named: "Glass")?.play() }
            self.host?.showPeek(symbol: symbol, tint: .orange, text: text)
        }
    }

    func start() {
        updateLiveActivity()
    }

    func stop() {
        model.stopAll()
        host?.setLiveActivity(nil, id: Self.panelID)
    }

    /// 흐르는 카운트다운(포모도로·타이머)을 먼저, 없으면 스톱워치. 멈춰 있으면 지운다.
    private func updateLiveActivity() {
        host?.setLiveActivity(settings.showLiveActivity ? Self.liveActivity(model) : nil, id: Self.panelID)
    }

    static func liveActivity(_ model: StopwatchModel) -> PluginLiveActivity? {
        let now = Date()
        if let interval = model.pomodoro.countdown.interval(at: now) {
            let focus = model.pomodoro.phase == .focus
            return PluginLiveActivity(symbol: focus ? "brain.head.profile" : "cup.and.saucer.fill",
                                      tint: focus ? .red : .green, timerInterval: interval, countsDown: true, panelID: panelID)
        }
        if let interval = model.timer.interval(at: now) {
            return PluginLiveActivity(symbol: "timer", tint: .orange, timerInterval: interval, countsDown: true, panelID: panelID)
        }
        if model.stopwatch.isRunning {
            let start = now.addingTimeInterval(-model.stopwatch.elapsed(at: now))
            return PluginLiveActivity(symbol: "stopwatch.fill", tint: .yellow,
                                      timerInterval: start...start.addingTimeInterval(24 * 3600), countsDown: false, panelID: panelID)
        }
        return nil
    }

    // MARK: 노치 화면

    var notchPanels: [PluginNotchPanel] {
        [PluginNotchPanel(id: Self.panelID, title: L("스톱워치"), symbol: "stopwatch") { [model] _ in
            AnyView(StopwatchPanelView(model: model))
        }]
    }

    // MARK: 설정·메뉴

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "stopwatch", title: L("스톱워치"), symbol: "stopwatch") { [settings] in
            AnyView(StopwatchSettingsView(settings: settings))
        }]
    }

    func menuItems() -> [NSMenuItem] {
        let open = NSMenuItem(title: L("스톱워치·타이머 열기"), action: #selector(openPanel), keyEquivalent: "")
        open.target = self
        open.image = NSImage(systemSymbolName: "stopwatch", accessibilityDescription: nil)
        let pomodoro = NSMenuItem(title: model.pomodoro.countdown.isRunning ? L("포모도로 일시정지") : L("포모도로 시작"),
                                  action: #selector(togglePomodoro), keyEquivalent: "")
        pomodoro.target = self
        pomodoro.image = NSImage(systemSymbolName: model.pomodoro.countdown.isRunning ? "pause.fill" : "play.fill",
                                 accessibilityDescription: nil)
        return [open, pomodoro]
    }

    @objc private func openPanel() { host?.toggleNotchPanel(id: Self.panelID) }
    @objc private func togglePomodoro() { model.togglePomodoro() }
}
