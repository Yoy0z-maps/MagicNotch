import AppKit
import Carbon.HIToolbox
import MagicNotchKit
import MemoCore
import SwiftUI

/// 메모 플러그인: 노치 위쪽 막대(핀 왼쪽)의 메모 버튼이나 ⌃⌥N으로 짧은 메모를 적는다
@objc(MemoPlugin)
final class MemoPlugin: NSObject, MagicNotchPlugin, PluginNotchPanels {
    static let panelID = "memo"

    let settings = MemoSettings()
    let store = MemoStore()
    let panelModel: MemoPanelModel
    private weak var host: (any PluginHost)?
    private var hotKey: HotKey?
    private(set) var hotKeyFailed = false
    private var running = false

    init(host: any PluginHost) {
        self.host = host
        panelModel = MemoPanelModel(store: store, settings: settings)
        super.init()
        settings.onChange = { [weak self] in self?.updateHotKey() }
    }

    func start() {
        running = true
        // 메모 파일은 켤 때 읽는다 (점검·그림 그리기에서는 켜지 않으므로 실제 메모를 읽지 않는다)
        store.load()
        updateHotKey()
    }

    func stop() {
        running = false
        hotKey = nil
        panelModel.dictation.cancel()
        store.clearUndo()
    }

    private func updateHotKey() {
        hotKey = nil
        hotKeyFailed = false
        guard running, settings.hotKeyEnabled else { return }
        hotKey = HotKey(keyCode: kVK_ANSI_N, modifiers: controlKey | optionKey) { [weak self] in
            self?.openPanel()
        }
        hotKeyFailed = hotKey == nil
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
            return AnyView(MemoSettingsView(settings: settings, store: store, hotKeyFailed: hotKeyFailed))
        }]
    }

    func menuItems() -> [NSMenuItem] {
        let item = NSMenuItem(title: L("메모 열기"), action: #selector(openPanel), keyEquivalent: "")
        item.target = self
        item.image = NSImage(systemSymbolName: "note.text", accessibilityDescription: nil)
        return [item]
    }
}
