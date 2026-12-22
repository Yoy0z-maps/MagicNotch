import AppKit
import MagicNotchKit
import Observation

/// 메뉴 막대 아이콘 숨기기.
///
/// 메뉴 막대에 화살표(‹ ›)와 구분선(|)을 둔다. ⌘를 누른 채 다른 앱 아이콘을 구분선 왼쪽으로 끌어 두면,
/// 화살표를 누를 때 구분선이 아주 길어지면서 그 왼쪽 아이콘들을 화면 밖으로 밀어낸다.
/// 다시 누르면 구분선이 원래 너비로 돌아와 아이콘이 보인다.
@MainActor
@Observable
final class MenuBarHider: NSObject {
    /// 지금 숨긴 상태인지
    private(set) var isCollapsed = false

    /// 구분선이 화살표 오른쪽에 있어 숨길 수 없을 때
    @ObservationIgnored var onInvalidPosition: (() -> Void)?

    @ObservationIgnored private let settings: MenuBarSettings
    @ObservationIgnored private var toggleItem: NSStatusItem?
    @ObservationIgnored private var separatorItem: NSStatusItem?
    @ObservationIgnored private var autoHideWork: DispatchWorkItem?

    /// 숨길 때 구분선 길이. 왼쪽 아이콘을 모두 화면 밖으로 밀어낼 만큼 길다.
    private static let collapsedLength: CGFloat = 10_000

    init(settings: MenuBarSettings) {
        self.settings = settings
        super.init()
    }

    /// 화살표·구분선을 만들고 자동 숨김을 시작한다
    func start() {
        settings.onChange = { [weak self] in
            guard let self, !self.isCollapsed else { return }
            self.scheduleAutoHide()
        }
        guard toggleItem == nil else { return }
        install()
        // 켜자마자는 보여 주고, 자동 숨김 시간이 지나면 숨긴다
        scheduleAutoHide()
    }

    /// 숨긴 아이콘을 다시 보이게 하고 화살표·구분선을 없앤다
    func stop() {
        settings.onChange = nil
        uninstall()
    }

    private func install() {
        // 나중에 만든 항목이 왼쪽에 놓인다: 마법봉 | 화살표 | 구분선 순서 (오른쪽에서 왼쪽으로)
        let toggle = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        toggle.autosaveName = "MagicNotchMenuBarToggle"
        toggle.button?.target = self
        toggle.button?.action = #selector(toggleClicked)
        toggle.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        toggle.button?.toolTip = L("메뉴 막대 아이콘 숨기기·보이기")

        let separator = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        separator.autosaveName = "MagicNotchMenuBarSeparator"
        separator.button?.toolTip = L("⌘를 누른 채 아이콘을 이 선 왼쪽으로 끌어 두면 숨길 수 있습니다")
        separator.button?.target = self
        separator.button?.action = #selector(toggleClicked)

        toggleItem = toggle
        separatorItem = separator
        setCollapsed(false)
    }

    private func uninstall() {
        autoHideWork?.cancel()
        autoHideWork = nil
        for item in [separatorItem, toggleItem].compactMap({ $0 }) {
            NSStatusBar.system.removeStatusItem(item)
        }
        separatorItem = nil
        toggleItem = nil
        isCollapsed = false
    }

    @objc private func toggleClicked() {
        if isCollapsed {
            setCollapsed(false)
            scheduleAutoHide()
        } else {
            collapse()
        }
        PluginEvent.post("menubar.toggled")
    }

    /// 숨긴다. 구분선이 화살표 오른쪽에 있으면 화살표까지 사라지므로 숨기지 않는다.
    func collapse() {
        guard toggleItem != nil else { return }
        guard isValidPosition else {
            onInvalidPosition?()
            return
        }
        setCollapsed(true)
    }

    func expand() {
        guard toggleItem != nil, isCollapsed else { return }
        setCollapsed(false)
        scheduleAutoHide()
    }

    private func setCollapsed(_ collapsed: Bool) {
        autoHideWork?.cancel()
        autoHideWork = nil
        isCollapsed = collapsed
        guard let toggle = toggleItem?.button, let separator = separatorItem else { return }
        let symbol = collapsed ? "chevron.left" : "chevron.right"
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: L("메뉴 막대 아이콘 숨기기·보이기"))?
            .withSymbolConfiguration(.init(pointSize: 12, weight: .semibold))
        image?.isTemplate = true
        toggle.image = image
        if collapsed {
            separator.button?.image = nil
            separator.length = Self.collapsedLength
        } else {
            separator.length = NSStatusItem.variableLength
            separator.button?.image = Self.separatorImage
        }
    }

    private var isValidPosition: Bool {
        guard let toggle = toggleItem?.button?.window?.frame, let separator = separatorItem?.button?.window?.frame else {
            return false
        }
        if NSApp.userInterfaceLayoutDirection == .rightToLeft {
            return separator.minX >= toggle.maxX - 1
        }
        return separator.maxX <= toggle.minX + 1
    }

    private func scheduleAutoHide() {
        autoHideWork?.cancel()
        autoHideWork = nil
        let seconds = settings.autoHideSeconds
        guard seconds > 0, toggleItem != nil else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.autoHideWork = nil
            // 메뉴 막대에서 아이콘을 쓰고 있으면 조금 더 기다린다
            if self.isPointerInMenuBar {
                self.retryAutoHide()
            } else {
                self.collapse()
            }
        }
        autoHideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + .seconds(seconds), execute: work)
    }

    private func retryAutoHide() {
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.autoHideWork = nil
            if self.isPointerInMenuBar { self.retryAutoHide() } else { self.collapse() }
        }
        autoHideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: work)
    }

    private var isPointerInMenuBar: Bool {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) else { return false }
        let menuBarHeight = max(screen.frame.maxY - screen.visibleFrame.maxY, 24)
        return mouse.y >= screen.frame.maxY - menuBarHeight
    }

    /// 세로 구분선 (템플릿)
    private static let separatorImage: NSImage = {
        let image = NSImage(size: NSSize(width: 8, height: 16), flipped: false) { rect in
            NSColor.black.withAlphaComponent(0.55).setFill()
            NSBezierPath(roundedRect: CGRect(x: rect.midX - 0.75, y: 2, width: 1.5, height: rect.height - 4),
                         xRadius: 0.75, yRadius: 0.75).fill()
            return true
        }
        image.isTemplate = true
        return image
    }()
}
