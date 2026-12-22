import CoreGraphics
import Foundation
import Testing
@testable import MenuBarTidy

@Suite struct PositionalChoiceTests {
    private let own = "app.magicnotch.MagicNotch"
    private let arrowLabel = "Hide or Show Menu Bar Icons"

    private func item(_ bundle: String, _ x: CGFloat, width: CGFloat = 24, label: String = "") -> MenuBarInventory.Item {
        MenuBarInventory.Item(bundleID: bundle, frame: CGRect(x: x, y: 0, width: width, height: 24), label: label)
    }

    /// 화살표 왼쪽 아이콘은 숨기고, 오른쪽 아이콘은 보이게 한다
    @Test func leftOfArrowIsHidden() {
        let items = [
            item("com.left.one", 900), item("com.left.two", 930),
            item(own, 960, label: arrowLabel),
            item("com.right", 1000), item(own, 1040, label: "Magic Notch"),
        ]
        let choices = MenuBarInventory.positionalChoices(items, arrowDescription: arrowLabel, ownBundle: own, notchRight: 850)
        #expect(choices == ["com.left.one": true, "com.left.two": true, "com.right": false])
    }

    /// 노치 밑(« 안)에 몰려 있는 아이콘은 위치를 믿을 수 없어 건너뛴다
    @Test func overflowedItemsAreSkipped() {
        let items = [item("com.overflow", 840), item(own, 900, label: arrowLabel), item("com.right", 950)]
        let choices = MenuBarInventory.positionalChoices(items, arrowDescription: arrowLabel, ownBundle: own, notchRight: 850)
        #expect(choices == ["com.right": false])
    }

    /// macOS의 « 버튼 왼쪽에 겹쳐 놓인 아이콘(« 안)은 건너뛴다
    @Test func itemsBehindOverflowButtonAreSkipped() {
        var chevron = item("com.apple.MenuBarAgent", 877, width: 17)
        chevron.role = "AXButton"
        let items = [
            item("com.hidden.a", 861, width: 34), item("com.hidden.b", 861, width: 34), chevron,
            item("com.visible", 901, width: 34), item(own, 960, label: arrowLabel), item("com.right", 1000),
        ]
        let choices = MenuBarInventory.positionalChoices(items, arrowDescription: arrowLabel, ownBundle: own, notchRight: 848.5)
        #expect(choices == ["com.visible": true, "com.right": false])
        // 화살표까지 « 안에 있으면 아무것도 정하지 않는다
        let hiddenArrow = [item(own, 860, label: arrowLabel), chevron, item("com.visible", 901)]
        #expect(MenuBarInventory.positionalChoices(hiddenArrow, arrowDescription: arrowLabel, ownBundle: own, notchRight: 848.5).isEmpty)
    }

    /// 화살표가 « 안에 있으면 아무것도 정하지 않는다
    @Test func arrowInOverflowDecidesNothing() {
        let items = [item("com.app", 900), item(own, 840, label: arrowLabel)]
        #expect(MenuBarInventory.positionalChoices(items, arrowDescription: arrowLabel, ownBundle: own, notchRight: 850).isEmpty)
        #expect(MenuBarInventory.positionalChoices([item("com.app", 900)], arrowDescription: arrowLabel,
                                                   ownBundle: own, notchRight: nil).isEmpty)
    }

    /// macOS 자체 항목은 건드리지 않고, 한 앱의 아이콘이 화살표 양쪽에 있으면 보이게 둔다
    @Test func systemItemsAndSplitAppsStayVisible() {
        let items = [
            item("com.apple.controlcenter", 900), item("com.split", 910),
            item(own, 960, label: arrowLabel), item("com.split", 1000),
        ]
        let choices = MenuBarInventory.positionalChoices(items, arrowDescription: arrowLabel, ownBundle: own, notchRight: nil)
        #expect(choices == ["com.split": false])
    }

    @Test func listsAppsWithIconsLeftToRight() {
        let items = [item("com.b", 1000), item("com.apple.clock", 1100), item("com.a", 900), item("com.b", 1020), item(own, 950)]
        #expect(MenuBarInventory.appsWithIcons(items, ownBundle: own) == ["com.a", "com.b"])
    }
}

@MainActor
@Suite struct HiddenAppSettingsTests {
    @Test func savesChoices() {
        let suite = "MenuBarTidyTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = MenuBarSettings(defaults: defaults)
        settings.updateHiddenApps(["com.a": true, "com.b": true])
        settings.setHidden(false, bundleID: "com.a")
        settings.updateHiddenApps(["com.c": false])
        #expect(settings.hiddenApps == ["com.b"])
        #expect(MenuBarSettings(defaults: defaults).hiddenApps == ["com.b"])
    }
}
