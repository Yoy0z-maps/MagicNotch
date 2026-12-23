import AppKit
import ArchiveCore
import MagicNotchKit
import SwiftUI

/// Keka 방식 압축 플러그인: Windows와 주고받아도 이름이 깨지지 않는 zip 만들기, 깨진 zip 풀기, 깨진 이름 고치기
@objc(CompressPlugin)
final class CompressPlugin: NSObject, MagicNotchPlugin, PluginFileOpening, PluginFileActions {
    let settings = CompressSettings()
    let service: ArchiveService
    private weak var host: (any PluginHost)?
    /// 앱에 맡긴 단축키 (설정 → 단축키에서 바꾼다. 처음에는 없음)
    private lazy var shortcuts = PluginShortcuts(host: host)
    private var window: CompressWindowController?

    init(host: any PluginHost) {
        self.host = host
        service = ArchiveService(settings: settings)
        super.init()
        service.host = host
    }

    func start() {
        shortcuts.register(PluginShortcut(id: "compress.window", title: L("압축 창 열기"), defaultCombo: nil)) { [weak self] in self?.openWindow() }
    }

    func stop() {
        shortcuts.unregisterAll()
        service.cancel()
        window?.close()
        window = nil
    }

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "compress", title: L("압축"), symbol: "archivebox") { [settings] in
            AnyView(CompressSettingsView(settings: settings))
        }]
    }

    func menuItems() -> [NSMenuItem] {
        let root = NSMenuItem(title: L("압축"), action: nil, keyEquivalent: "")
        root.image = NSImage(systemSymbolName: "archivebox", accessibilityDescription: nil)
        let menu = NSMenu()
        @discardableResult
        func add(_ title: String, _ symbol: String, _ action: Selector) -> NSMenuItem {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            menu.addItem(item)
            return item
        }
        shortcuts.apply("compress.window", to: add(L("압축 창 열기"), "macwindow", #selector(openWindow)))
        menu.addItem(.separator())
        add(L("압축하기 (Windows 호환)…"), "archivebox", #selector(chooseToCompress))
        add(L("압축 풀기…"), "shippingbox", #selector(chooseToExtract))
        add(L("깨진 파일 이름 고치기…"), "character.textbox", #selector(chooseToRepair))
        root.submenu = menu
        return [root]
    }

    // MARK: 파일 열기 ("다음으로 열기 → Magic Notch")

    var openableFileExtensions: Set<String> { ArchiveKind.openableExtensions }

    func openFiles(_ urls: [URL]) {
        service.extract(urls)
    }

    // MARK: 파일 트레이 동작

    func fileActions(for urls: [URL]) -> [PluginFileAction] {
        var actions = [PluginFileAction(id: "compress.zip", title: L("압축하기 (Windows 호환)"), symbol: "archivebox") { [service] in
            service.compress($0)
        }]
        if urls.contains(where: { ArchiveKind(url: $0) != nil }) {
            actions.append(PluginFileAction(id: "compress.extract", title: L("압축 풀기"), symbol: "shippingbox") { [service] urls in
                service.extract(urls.filter { ArchiveKind(url: $0) != nil })
            })
        }
        actions.append(PluginFileAction(id: "compress.repair", title: L("깨진 파일 이름 고치기"), symbol: "character.textbox") { [service] in
            service.repairNames($0)
        })
        return actions
    }

    // MARK: 메뉴 동작

    @objc func openWindow() {
        if window == nil {
            window = CompressWindowController(service: service, settings: settings) { [weak host] in
                host?.openSettings(paneID: "compress")
            }
        }
        window?.show()
    }

    @objc private func chooseToCompress() {
        guard let urls = choose(L("압축할 파일이나 폴더를 고르세요"), button: L("압축"), directories: true) else { return }
        service.compress(urls)
    }

    @objc private func chooseToExtract() {
        guard let urls = choose(L("풀 압축 파일을 고르세요"), button: L("풀기"), directories: false) else { return }
        service.extract(urls)
    }

    @objc private func chooseToRepair() {
        guard let urls = choose(L("이름이 깨진 파일이나 폴더를 고르세요"), button: L("고치기"), directories: true) else { return }
        service.repairNames(urls)
    }

    private func choose(_ message: String, button: String, directories: Bool) -> [URL]? {
        NSApp.activate()
        let panel = NSOpenPanel()
        panel.message = message
        panel.prompt = button
        panel.allowsMultipleSelection = true
        panel.canChooseFiles = true
        panel.canChooseDirectories = directories
        return panel.runModal() == .OK && !panel.urls.isEmpty ? panel.urls : nil
    }
}
