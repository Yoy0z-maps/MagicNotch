import AppKit
import Carbon.HIToolbox
import MagicNotchKit
import SwiftUI

/// 작업 공간 플러그인 (예전 매직의 "앱 배치"):
/// 박수 두 번, 손 제스처, 단축키, iPhone 근접 감지 플러그인의 알림으로 정해 둔 앱들을 열고 정해 둔 화면·자리에 놓는다.
/// 창을 끌어 화면 가장자리에 붙이는 "창 정렬" 플러그인과는 다르다: 이쪽은 앱 묶음을 한 번에 연다.
@objc(WorkspacePlugin)
final class WorkspacePlugin: NSObject, MagicNotchPlugin {
    private let host: any PluginHost
    private let displayLayout = DisplayLayoutManager()
    let trigger: LayoutTriggerManager
    /// 앱에 맡기는 단축키 (설정 → 단축키에서 바꾼다)
    static let clapShortcutID = "workspace.clap"
    static let runShortcutID = "workspace.run"
    private lazy var shortcuts = PluginShortcuts(host: host)
    private var eventObserver: NSObjectProtocol?
    private var running = false

    init(host: any PluginHost) {
        self.host = host
        trigger = LayoutTriggerManager(displayLayout: displayLayout)
        super.init()
        trigger.onTriggered = { [weak self] source in
            self?.host.showPeek(symbol: "rectangle.3.group.fill", tint: .purple, text: source ?? L("작업 공간"))
            PluginEvent.post("workspace.opened")
        }
    }

    func start() {
        guard !running else { return }
        running = true
        trigger.start()
        // 박수 감지 켜기·끄기. 처음에는 ⌃⌥⌘M (예전 MacMagic과 같은 단축키), 설정 → 단축키에서 바꾼다
        shortcuts.register(PluginShortcut(id: Self.runShortcutID, title: L("지금 작업 공간 열기"), defaultCombo: nil)) { [weak self] in
            self?.trigger.trigger()
        }
        shortcuts.register(PluginShortcut(id: Self.clapShortcutID, title: L("박수 감지 켜기·끄기"),
                                          defaultCombo: KeyCombo(keyCode: kVK_ANSI_M, modifiers: cmdKey | optionKey | controlKey))) { [weak self] in
            self?.toggleClapListening()
        }
        // iPhone 근접 감지 플러그인이 "가까이 왔다"고 알리면 연다
        eventObserver = NotificationCenter.default.addObserver(forName: PluginEvent.notification, object: nil, queue: .main) { [weak self] note in
            let name = note.userInfo?[PluginEvent.nameKey] as? String
            MainActor.assumeIsolated {
                guard let self, self.running, name == "workspace.run.proximity" else { return }
                self.trigger.trigger(source: L("iPhone 근접"))
            }
        }
        host.setNeedsMenuUpdate()
    }

    func stop() {
        running = false
        trigger.stop()
        shortcuts.unregisterAll()
        if let eventObserver { NotificationCenter.default.removeObserver(eventObserver) }
        eventObserver = nil
    }

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "workspace", title: L("작업 공간"), symbol: "rectangle.3.group") { [trigger, displayLayout] in
            AnyView(WorkspacePane(trigger: trigger, displayLayout: displayLayout))
        }]
    }

    func menuItems() -> [NSMenuItem] {
        let run = NSMenuItem(title: L("지금 작업 공간 열기"), action: #selector(runNow), keyEquivalent: "")
        run.target = self
        run.image = NSImage(systemSymbolName: "rectangle.3.group", accessibilityDescription: nil)
        shortcuts.apply(Self.runShortcutID, to: run)
        let clap = NSMenuItem(title: L("박수 감지"), action: #selector(toggleClap), keyEquivalent: "")
        shortcuts.apply(Self.clapShortcutID, to: clap)
        clap.target = self
        clap.state = trigger.isListening ? .on : .off
        clap.isEnabled = trigger.profile.clapEnabled
        return [run, clap]
    }

    @objc private func runNow() { trigger.trigger() }
    @objc private func toggleClap() { toggleClapListening() }

    private func toggleClapListening() {
        guard trigger.profile.clapEnabled else {
            host.showPeek(symbol: "hands.clap", tint: .white.opacity(0.6), text: L("설정에서 박수 감지를 켜 주세요"))
            return
        }
        trigger.toggleListening()
        host.showPeek(symbol: trigger.isListening ? "hands.clap.fill" : "hands.clap",
                      tint: trigger.isListening ? .green : .white.opacity(0.6),
                      text: trigger.isListening ? L("박수 감지 켬") : L("박수 감지 끔"))
        host.setNeedsMenuUpdate()
    }
}

struct WorkspacePane: View {
    @ObservedObject var trigger: LayoutTriggerManager
    @ObservedObject var displayLayout: DisplayLayoutManager

    var body: some View {
        LayoutSettingsView(displayLayout: displayLayout, profile: $trigger.profile, onTriggerTest: { trigger.trigger() })
    }
}
