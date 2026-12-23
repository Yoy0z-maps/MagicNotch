import AppKit
import Carbon.HIToolbox
import MagicNotchKit
import MemoCore
import SwiftUI

/// 메모 플러그인: 노치 위쪽 막대(핀 왼쪽)의 메모 버튼이나 단축키(처음에는 ⌃⌥N)로 짧은 메모를 적는다
@objc(MemoPlugin)
final class MemoPlugin: NSObject, MagicNotchPlugin, PluginNotchPanels {
    static let panelID = "memo"

    let settings = MemoSettings()
    let store = MemoStore()
    let panelModel: MemoPanelModel
    private weak var host: (any PluginHost)?
    private var running = false
    private var shortcutObserver: NSObjectProtocol?
    /// 앱에 맡기는 단축키 (설정 → 단축키에서 바꾼다)
    static let shortcutID = "memo.open"
    static let defaultCombo = KeyCombo(keyCode: kVK_ANSI_N, modifiers: controlKey | optionKey)

    init(host: any PluginHost) {
        self.host = host
        panelModel = MemoPanelModel(store: store, settings: settings)
        super.init()
        // 켜기 전(스토어 그림·점검)에는 처음 단축키를 보여 준다. 켜면 앱에서 지금 조합을 읽는다.
        panelModel.shortcutText = settings.hotKeyEnabled ? Self.defaultCombo.displayString : nil
        settings.onChange = { [weak self] in self?.updateHotKey() }
    }

    func start() {
        running = true
        // 메모 파일은 켤 때 읽는다 (점검·그림 그리기에서는 켜지 않으므로 실제 메모를 읽지 않는다)
        store.load()
        updateHotKey()
        shortcutObserver = NotificationCenter.default.addObserver(forName: ShortcutEvents.didChange, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateShortcutText() }
        }
    }

    func stop() {
        running = false
        host?.unregisterShortcut(id: Self.shortcutID)
        if let shortcutObserver { NotificationCenter.default.removeObserver(shortcutObserver) }
        shortcutObserver = nil
        panelModel.dictation.cancel()
        store.clearUndo()
    }

    private func updateHotKey() {
        guard running, settings.hotKeyEnabled else {
            host?.unregisterShortcut(id: Self.shortcutID)
            updateShortcutText()
            return
        }
        host?.registerShortcut(PluginShortcut(id: Self.shortcutID, title: L("메모 열기"), defaultCombo: Self.defaultCombo)) { [weak self] in
            self?.openPanel()
        }
        updateShortcutText()
    }

    /// 노치 화면과 설정에 보이는 지금 단축키
    private func updateShortcutText() {
        panelModel.shortcutText = settings.hotKeyEnabled ? host?.currentShortcut(id: Self.shortcutID)?.displayString : nil
    }

    @objc func openPanel() {
        host?.toggleNotchPanel(id: Self.panelID)
    }

    // MARK: 노치 화면

    var notchPanels: [PluginNotchPanel] {
        [PluginNotchPanel(id: Self.panelID, title: L("메모"), symbol: "note.text") { [panelModel] context in
            AnyView(MemoPanelView(model: panelModel, context: context))
        }]
    }

    // MARK: 설정·메뉴

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "memo", title: L("메모"), symbol: "note.text") { [weak self] in
            guard let self else { return AnyView(EmptyView()) }
            return AnyView(MemoSettingsView(settings: settings, store: store, panelModel: panelModel) { [weak self] in
                self?.host?.openShortcutSettings()
            })
        }]
    }

    func menuItems() -> [NSMenuItem] {
        let item = NSMenuItem(title: L("메모 열기"), action: #selector(openPanel), keyEquivalent: "")
        item.target = self
        item.image = NSImage(systemSymbolName: "note.text", accessibilityDescription: nil)
        return [item]
    }
}
