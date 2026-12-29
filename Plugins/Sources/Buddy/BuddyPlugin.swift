import AppKit
import BuddyCore
import MagicNotchKit
import SwiftUI

/// 메뉴 막대 친구 플러그인: CPU를 많이 쓸수록 빨라지는 메뉴 막대 캐릭터와 마법봉 이펙트
@objc(BuddyPlugin)
final class BuddyPlugin: NSObject, MagicNotchPlugin, NSMenuDelegate {
    static let pluginID = "buddy"
    static let symbol = "hare"

    let settings = BuddySettings()
    let animator = BuddyAnimator()
    private weak var host: (any PluginHost)?
    /// 마법봉 자리의 그림
    private let mainFrames = BuddyFrameCache()
    /// 마법봉 옆에 따로 둔 캐릭터
    private let sideFrames = BuddyFrameCache()
    private var sideItem: NSStatusItem?
    private var running = false

    init(host: any PluginHost) {
        self.host = host
        super.init()
        animator.onFrame = { [weak self] in self?.show(frame: $0) }
        settings.onChange = { [weak self] in
            guard let self, running else { return }
            updateSideItem()
            animator.redraw()
            PluginEvent.post("buddy.changed")
        }
    }

    func start() {
        guard !running else { return }
        running = true
        updateSideItem()
        animator.start()
    }

    func stop() {
        running = false
        animator.stop()
        host?.setMenuBarIcon(nil, id: Self.pluginID)
        updateSideItem()
        mainFrames.clear()
    }

    // MARK: 메뉴 막대

    /// 캐릭터를 마법봉과 따로 보이는지
    private var showsSideItem: Bool { running && settings.placement == .beside && settings.character != .wand }

    private var percentText: String? {
        settings.showPercent ? animator.usage.map { "\(Int(($0 * 100).rounded()))%" } ?? "–" : nil
    }

    private func show(frame: Int) {
        let tier = animator.tier, colorful = settings.colorful
        if let sideItem {
            host?.setMenuBarIcon(mainFrames.image(.wand, frame: frame, tier: tier, colorful: colorful, text: nil), id: Self.pluginID)
            sideItem.button?.image = sideFrames.image(settings.character, frame: frame, tier: tier, colorful: colorful, text: percentText)
        } else {
            host?.setMenuBarIcon(mainFrames.image(settings.character, frame: frame, tier: tier, colorful: colorful, text: percentText),
                                 id: Self.pluginID)
        }
    }

    private func updateSideItem() {
        if showsSideItem {
            guard sideItem == nil else { return }
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            item.autosaveName = "MagicNotchBuddy"
            item.button?.setAccessibilityLabel(L("메뉴 막대 친구"))
            item.menu = makeMenu()
            sideItem = item
        } else if let item = sideItem {
            NSStatusBar.system.removeStatusItem(item)
            sideItem = nil
            sideFrames.clear()
        }
    }

    // MARK: 메뉴

    func menuItems() -> [NSMenuItem] {
        let item = NSMenuItem(title: L("메뉴 막대 친구"), action: nil, keyEquivalent: "")
        item.image = NSImage(systemSymbolName: Self.symbol, accessibilityDescription: nil)
        item.submenu = makeMenu()
        return [item]
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        fill(menu)
        return menu
    }

    /// 열 때마다 지금 사용률과 고른 캐릭터로 다시 채운다
    func menuNeedsUpdate(_ menu: NSMenu) { fill(menu) }

    private func fill(_ menu: NSMenu) {
        menu.removeAllItems()
        let usage = NSMenuItem(title: L("CPU 사용량: \(usageText)"), action: nil, keyEquivalent: "")
        usage.isEnabled = false
        menu.addItem(usage)
        menu.addItem(.separator())
        for character in BuddyCharacter.allCases {
            let item = NSMenuItem(title: character.title, action: #selector(pickCharacter(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = character.rawValue
            item.state = character == settings.character ? .on : .off
            item.image = BuddyRenderer.image(character, frame: 2, tier: .calm, colorful: false)
            menu.addItem(item)
        }
        menu.addItem(.separator())
        let open = NSMenuItem(title: L("메뉴 막대 친구 설정…"), action: #selector(openSettings), keyEquivalent: "")
        open.target = self
        menu.addItem(open)
    }

    var usageText: String { animator.usage.map { "\(Int(($0 * 100).rounded()))%" } ?? "–" }

    @objc private func pickCharacter(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let character = BuddyCharacter(rawValue: raw) else { return }
        settings.character = character
    }

    @objc private func openSettings() { host?.openSettings(paneID: Self.pluginID) }

    // MARK: 설정

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: Self.pluginID, title: L("메뉴 막대 친구"), symbol: Self.symbol) { [settings, animator] in
            AnyView(BuddySettingsView(settings: settings, animator: animator))
        }]
    }
}
