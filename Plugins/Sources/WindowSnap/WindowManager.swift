import AppKit
import ApplicationServices
import MagicNotchKit
import Observation
import WindowSnapCore

/// 화면 정보 (왼쪽 위 원점 전역 좌표)
struct WindowScreen: Equatable {
    let frame: CGRect
    /// 메뉴 막대·Dock을 뺀 영역
    let visible: CGRect

    @MainActor static var primaryHeight: CGFloat { NSScreen.screens.first?.frame.height ?? 0 }

    @MainActor static var all: [WindowScreen] {
        let height = primaryHeight
        return NSScreen.screens.map {
            WindowScreen(frame: WindowLayout.flip($0.frame, primaryHeight: height),
                         visible: WindowLayout.flip($0.visibleFrame, primaryHeight: height))
        }
    }

    @MainActor static func containing(_ frame: CGRect) -> WindowScreen? {
        let screens = all
        guard let best = WindowLayout.screen(for: frame, in: screens.map(\.frame)) else { return nil }
        return screens.first { $0.frame == best }
    }

    /// 마우스 위치 (왼쪽 위 원점)
    @MainActor static var mouseLocation: CGPoint {
        WindowLayout.flip(NSEvent.mouseLocation, primaryHeight: primaryHeight)
    }
}

/// 손쉬운 사용 API로 다른 앱의 창을 읽고 옮긴다
enum AXWindow {
    static func frame(of window: AXUIElement) -> CGRect? {
        var positionRef: CFTypeRef?
        var sizeRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionRef) == .success,
              AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeRef) == .success,
              let positionRef, let sizeRef,
              CFGetTypeID(positionRef) == AXValueGetTypeID(), CFGetTypeID(sizeRef) == AXValueGetTypeID()
        else { return nil }
        var position = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(positionRef as! AXValue, .cgPoint, &position),
              AXValueGetValue(sizeRef as! AXValue, .cgSize, &size) else { return nil }
        return CGRect(origin: position, size: size)
    }

    static func setFrame(_ frame: CGRect, of window: AXUIElement, app: AXUIElement) {
        // 일부 앱(Chrome 등)은 이 값이 켜져 있으면 크기 바꾸기가 느리고 틀어진다. 잠깐 끄고 되돌린다.
        let enhancedKey = "AXEnhancedUserInterface" as CFString
        var enhancedRef: CFTypeRef?
        let enhanced = AXUIElementCopyAttributeValue(app, enhancedKey, &enhancedRef) == .success
            && (enhancedRef as? Bool) == true
        if enhanced { AXUIElementSetAttributeValue(app, enhancedKey, kCFBooleanFalse) }
        defer { if enhanced { AXUIElementSetAttributeValue(app, enhancedKey, kCFBooleanTrue) } }

        var size = frame.size
        var position = frame.origin
        guard let sizeValue = AXValueCreate(.cgSize, &size), let positionValue = AXValueCreate(.cgPoint, &position) else { return }
        // 다른 화면으로 옮길 때 지금 화면 크기에 막히지 않도록 크기 → 위치 → 크기 순서로 정한다
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, positionValue)
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
    }

    static func isFullScreen(_ window: AXUIElement) -> Bool {
        var ref: CFTypeRef?
        return AXUIElementCopyAttributeValue(window, "AXFullScreen" as CFString, &ref) == .success && (ref as? Bool) == true
    }

    /// 앱의 지금 창 (포커스된 창, 없으면 주 창)
    static func focusedWindow(of pid: pid_t) -> (window: AXUIElement, app: AXUIElement)? {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.5)
        for attribute in [kAXFocusedWindowAttribute, kAXMainWindowAttribute] {
            var ref: CFTypeRef?
            if AXUIElementCopyAttributeValue(app, attribute as CFString, &ref) == .success, let ref,
               CFGetTypeID(ref) == AXUIElementGetTypeID() {
                return (ref as! AXUIElement, app)
            }
        }
        return nil
    }

    /// 화면의 한 점 아래에 있는 창
    static func window(at point: CGPoint) -> (window: AXUIElement, app: AXUIElement, pid: pid_t)? {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, 0.3)
        var element: AXUIElement?
        guard AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &element) == .success,
              let element else { return nil }
        var window = element
        var roleRef: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &roleRef)
        if (roleRef as? String) != kAXWindowRole {
            var windowRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(element, kAXWindowAttribute as CFString, &windowRef) == .success,
                  let windowRef, CFGetTypeID(windowRef) == AXUIElementGetTypeID() else { return nil }
            window = windowRef as! AXUIElement
        }
        var pid: pid_t = 0
        guard AXUIElementGetPid(window, &pid) == .success else { return nil }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.5)
        return (window, app, pid)
    }
}

/// 사전 키로 쓰는 손쉬운 사용 요소 (같은 창이면 같은 키)
private struct AXKey: Hashable {
    let element: AXUIElement
    static func == (lhs: AXKey, rhs: AXKey) -> Bool { CFEqual(lhs.element, rhs.element) }
    func hash(into hasher: inout Hasher) { hasher.combine(CFHash(element)) }
}

/// 창 정렬: ⌃⌥ 단축키, 메뉴 막대 메뉴, 화면 가장자리로 끌기
@MainActor
@Observable
final class WindowManager: NSObject {
    /// 정렬할 창
    private enum Target {
        /// 이 앱의 창 (설정·온보딩). 손쉬운 사용 권한 없이 바로 옮긴다.
        case own(NSWindow)
        case other(window: AXUIElement, app: AXUIElement)

        var key: AnyHashable {
            switch self {
            case .own(let window): AnyHashable(ObjectIdentifier(window))
            case .other(let window, _): AnyHashable(AXKey(element: window))
            }
        }

        @MainActor var frame: CGRect? {
            switch self {
            case .own(let window): WindowLayout.flip(window.frame, primaryHeight: WindowScreen.primaryHeight)
            case .other(let window, _): AXWindow.frame(of: window)
            }
        }

        @MainActor func setFrame(_ frame: CGRect) {
            switch self {
            case .own(let window):
                window.setFrame(WindowLayout.flip(frame, primaryHeight: WindowScreen.primaryHeight), display: true, animate: true)
            case .other(let window, let app):
                AXWindow.setFrame(frame, of: window, app: app)
            }
        }
    }

    /// 같은 일을 하는 다른 창 정렬 앱 (실행 중이면 단축키·끌기가 겹칠 수 있다)
    static let knownWindowManagers: Set<String> = [
        "com.crowdcafe.windowmagnet", "com.knollsoft.Rectangle", "com.knollsoft.Hookshot",
        "com.divisiblebyzero.Spectacle", "com.manytricks.Moom", "com.hegenberg.BetterSnapTool",
        "com.mizage.Divvy", "com.mizage.direct.Divvy", "com.MrKai77.Loop",
    ]

    /// 실행 중인 다른 창 정렬 앱 이름
    private(set) var conflictingApp: String?
    /// 등록하지 못한 단축키
    private(set) var failedShortcuts: Set<WindowAction> = []

    /// 손쉬운 사용 권한이 없어 다른 앱 창을 옮기지 못했을 때
    @ObservationIgnored var onNeedsPermission: (() -> Void)?

    @ObservationIgnored private let settings: WindowSnapSettings
    @ObservationIgnored private let snapper = WindowSnapper()
    @ObservationIgnored private var hotKeys: [HotKey] = []
    /// 되돌릴 위치 (처음 정렬하기 전 위치)
    @ObservationIgnored private var restoreFrames: [AnyHashable: CGRect] = [:]
    /// 마지막으로 맞춰 둔 위치. 그 뒤 사용자가 창을 옮겼는지 알아보는 데 쓴다.
    @ObservationIgnored private var appliedFrames: [AnyHashable: CGRect] = [:]
    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    init(settings: WindowSnapSettings) {
        self.settings = settings
        super.init()
        snapper.onSnap = { [weak self] window, app, action, original, screen in
            self?.snap(window: window, app: app, action: action, original: original, screen: screen)
        }
    }

    func start() {
        settings.onChange = { [weak self] in self?.applySettings() }
        applySettings()
        refreshConflicts()
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            observers.append(workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refreshConflicts() }
            })
        }
    }

    /// 단축키·끌기 감시·관찰을 모두 끈다 (플러그인 끄기)
    func stop() {
        settings.onChange = nil
        hotKeys = []
        failedShortcuts = []
        snapper.isEnabled = false
        let workspace = NSWorkspace.shared.notificationCenter
        for observer in observers { workspace.removeObserver(observer) }
        observers = []
    }

    private func applySettings() {
        if settings.shortcutsEnabled {
            if hotKeys.isEmpty { registerHotKeys() }
        } else {
            hotKeys = []
            failedShortcuts = []
        }
        snapper.isEnabled = settings.dragSnapEnabled
    }

    private func registerHotKeys() {
        var failed: Set<WindowAction> = []
        hotKeys = WindowAction.allCases.compactMap { action in
            let shortcut = action.shortcut
            let hotKey = HotKey(keyCode: shortcut.keyCode, modifiers: shortcut.carbonModifiers) { [weak self] in
                self?.perform(action)
            }
            if hotKey == nil { failed.insert(action) }
            return hotKey
        }
        failedShortcuts = failed
    }

    private func refreshConflicts() {
        conflictingApp = NSWorkspace.shared.runningApplications
            .first { Self.knownWindowManagers.contains($0.bundleIdentifier ?? "") }?
            .localizedName
    }

    // MARK: 정렬

    func perform(_ action: WindowAction) {
        guard let target = currentTarget(askForPermission: true), let current = target.frame,
              let screen = WindowScreen.containing(current) else { return }
        let goal: CGRect?
        switch action {
        case .restore:
            goal = restoreFrames[target.key]
        case .nextDisplay, .previousDisplay:
            let screens = WindowScreen.all
            goal = WindowLayout.neighbor(of: screen.frame, in: screens.map(\.frame), forward: action == .nextDisplay)
                .flatMap { next in screens.first { $0.frame == next } }
                .map { WindowLayout.move(current, from: screen.visible, to: $0.visible) }
        default:
            goal = WindowLayout.targetFrame(for: action, current: current, visible: screen.visible)
        }
        guard let goal else {
            NSSound.beep()
            return
        }
        apply(goal, to: target, current: current, action: action)
    }

    /// 화면 가장자리로 끌어 놓은 창을 맞춘다
    private func snap(window: AXUIElement, app: AXUIElement, action: WindowAction, original: CGRect, screen: WindowScreen) {
        guard let goal = WindowLayout.targetFrame(for: action, current: original, visible: screen.visible) else { return }
        apply(goal, to: .other(window: window, app: app), current: original, action: action)
    }

    private func apply(_ goal: CGRect, to target: Target, current: CGRect, action: WindowAction) {
        let key = target.key
        if action == .restore {
            restoreFrames[key] = nil
            appliedFrames[key] = nil
        } else if restoreFrames[key] == nil || !(appliedFrames[key].map { Self.isClose($0, current) } ?? false) {
            // 처음 정렬하거나, 지난번에 맞춘 뒤 사용자가 창을 옮겼으면 지금 위치를 되돌릴 곳으로 기억한다
            restoreFrames[key] = current
        }
        target.setFrame(goal)
        if action != .restore {
            appliedFrames[key] = target.frame ?? goal
        }
        // 닫힌 창의 기록이 쌓이지 않게 오래된 것부터 버린다
        if restoreFrames.count > 64 {
            for staleKey in restoreFrames.keys.prefix(restoreFrames.count - 64) {
                restoreFrames[staleKey] = nil
                appliedFrames[staleKey] = nil
            }
        }
        PluginEvent.post("windowsnap.arranged")
    }

    private static func isClose(_ a: CGRect, _ b: CGRect) -> Bool {
        abs(a.minX - b.minX) <= 2 && abs(a.minY - b.minY) <= 2 && abs(a.width - b.width) <= 2 && abs(a.height - b.height) <= 2
    }

    /// 지금 맨 앞 앱의 창. 이 앱이 맨 앞이면 이 앱의 창(설정·온보딩)을 옮긴다.
    private func currentTarget(askForPermission: Bool) -> Target? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        if app.processIdentifier == getpid() {
            let window = [NSApp.keyWindow, NSApp.mainWindow]
                .compactMap { $0 }
                .first { $0.styleMask.contains(.titled) && $0.isVisible }
            return window.map(Target.own)
        }
        guard AXIsProcessTrusted() else {
            if askForPermission { onNeedsPermission?() }
            return nil
        }
        guard let (window, axApp) = AXWindow.focusedWindow(of: app.processIdentifier),
              !AXWindow.isFullScreen(window) else { return nil }
        return .other(window: window, app: axApp)
    }

    var canRestoreCurrentWindow: Bool {
        guard let target = currentTarget(askForPermission: false) else { return false }
        return restoreFrames[target.key] != nil
    }

    // MARK: 메뉴

    /// 메뉴 막대 메뉴의 "창 정렬" 하위 메뉴
    func makeMenu() -> NSMenu {
        let menu = NSMenu(title: L("창 정렬"))
        for group in WindowAction.Group.allCases {
            if !menu.items.isEmpty { menu.addItem(.separator()) }
            for action in WindowAction.actions(in: group) {
                let item = NSMenuItem(title: action.title, action: #selector(menuAction(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = action.rawValue
                item.image = action.icon()
                menu.addItem(item)
            }
        }
        menu.delegate = self
        return menu
    }

    @objc private func menuAction(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let action = WindowAction(rawValue: raw) else { return }
        perform(action)
    }
}

extension WindowManager: NSMenuDelegate, NSMenuItemValidation {
    func menuNeedsUpdate(_ menu: NSMenu) {
        // 단축키를 켰을 때만 메뉴에 단축키를 보인다
        let showShortcuts = settings.shortcutsEnabled
        for item in menu.items {
            guard let raw = item.representedObject as? String, let action = WindowAction(rawValue: raw) else { continue }
            let shortcut = action.shortcut
            item.keyEquivalent = showShortcuts ? shortcut.keyEquivalent : ""
            item.keyEquivalentModifierMask = showShortcuts ? shortcut.modifierFlags : []
        }
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        guard let raw = item.representedObject as? String, let action = WindowAction(rawValue: raw) else { return true }
        switch action {
        case .nextDisplay, .previousDisplay: return NSScreen.screens.count > 1
        case .restore: return canRestoreCurrentWindow
        default: return true
        }
    }
}
