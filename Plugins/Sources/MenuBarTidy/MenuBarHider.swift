import AppKit
import ApplicationServices
import MagicNotchKit
import Observation

/// 메뉴 막대 아이콘 숨기기.
///
/// macOS 27부터: 메뉴 막대에 화살표 하나만 둔다. 화살표를 누르면 '숨길 앱'의 아이콘을 macOS의
/// 메뉴 막대 허용 목록(MenuBarClientCore)으로 숨기고, 다시 누르면 허용 목록을 풀어 돌려놓는다.
/// 숨길 앱은 ⌘를 누른 채 아이콘을 화살표 왼쪽으로 끌어 두거나(손쉬운 사용 권한으로 위치를 읽는다)
/// 설정에서 고른다. macOS 27은 모든 아이콘을 한 창에 그려서, 예전처럼 구분선을 늘려 밀어내는 방법이
/// 듣지 않는다. 이 방법은 Hidden Bar(MIT)가 macOS 27에서 쓰는 방식을 참고했다.
///
/// macOS 26: 화살표와 구분선(|)을 둔다. 구분선 왼쪽에 끌어 둔 아이콘을, 화살표를 누를 때
/// 구분선을 아주 길게 늘려 화면 밖으로 밀어낸다.
@MainActor
@Observable
final class MenuBarHider: NSObject {
    /// 지금 숨긴 상태인지
    private(set) var isCollapsed = false
    /// macOS 27 방식(허용 목록)을 쓰는지
    let usesNativeHiding: Bool

    /// 숨기지 못했을 때 알림 (아이콘, 색, 문구)
    @ObservationIgnored var onNotice: ((String, NSColor, String) -> Void)?
    /// 손쉬운 사용 권한이 필요할 때
    @ObservationIgnored var onNeedsAccessibility: (() -> Void)?
    @ObservationIgnored var isAccessibilityTrusted: () -> Bool = { AXIsProcessTrusted() }

    @ObservationIgnored private let settings: MenuBarSettings
    @ObservationIgnored private var toggleItem: NSStatusItem?
    @ObservationIgnored private var separatorItem: NSStatusItem?
    @ObservationIgnored private var autoHideWork: DispatchWorkItem?
    @ObservationIgnored private var visibility: NativeVisibility?
    @ObservationIgnored private var launchObserver: NSObjectProtocol?
    /// 이 macOS가 허용 목록을 거부했다 (다시 시도하지 않는다)
    @ObservationIgnored private var nativeRefused = false
    @ObservationIgnored private var busy = false

    /// 숨길 때 구분선 길이(macOS 26). 왼쪽 아이콘을 모두 화면 밖으로 밀어낼 만큼 길다.
    private static let collapsedLength: CGFloat = 10_000

    init(settings: MenuBarSettings) {
        self.settings = settings
        self.usesNativeHiding = NativeVisibility.isAvailable
        super.init()
    }

    /// 화살표(·구분선)를 만들고 자동 숨김을 시작한다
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
        // 나중에 만든 항목이 왼쪽에 놓인다: 마법봉 | 화살표 (| 구분선) 순서 (오른쪽에서 왼쪽으로)
        let toggle = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        toggle.autosaveName = "MagicNotchMenuBarToggle"
        toggle.button?.target = self
        toggle.button?.action = #selector(toggleClicked)
        toggle.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        toggle.button?.toolTip = L("메뉴 막대 아이콘 숨기기·보이기")
        toggleItem = toggle

        if !usesNativeHiding {
            let separator = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            separator.autosaveName = "MagicNotchMenuBarSeparator"
            separator.button?.toolTip = L("⌘를 누른 채 아이콘을 이 선 왼쪽으로 끌어 두면 숨길 수 있습니다")
            separator.button?.target = self
            separator.button?.action = #selector(toggleClicked)
            separatorItem = separator
        } else {
            // 숨긴 동안 새로 켠 앱은 숨길 앱이 아니면 보이게 둔다
            launchObserver = NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.refreshNativeHold() }
            }
        }
        setCollapsed(false)
    }

    private func uninstall() {
        autoHideWork?.cancel()
        autoHideWork = nil
        visibility?.release()
        visibility = nil
        if let launchObserver { NSWorkspace.shared.notificationCenter.removeObserver(launchObserver) }
        launchObserver = nil
        for item in [separatorItem, toggleItem].compactMap({ $0 }) {
            NSStatusBar.system.removeStatusItem(item)
        }
        separatorItem = nil
        toggleItem = nil
        isCollapsed = false
    }

    @objc private func toggleClicked() {
        toggle()
        PluginEvent.post("menubar.toggled")
    }

    /// 숨긴 아이콘을 보이거나 숨긴다 (화살표 클릭·단축키)
    func toggle() {
        if isCollapsed {
            expand()
        } else {
            collapse(manual: true)
        }
    }

    /// 숨긴다
    func collapse() { collapse(manual: true) }

    private func collapse(manual: Bool) {
        guard toggleItem != nil, !isCollapsed, !busy else { return }
        if usesNativeHiding {
            collapseNative(manual: manual)
        } else {
            // 구분선이 화살표 오른쪽에 있으면 화살표까지 사라지므로 숨기지 않는다
            guard isValidLegacyPosition else {
                if manual { notice("arrow.left.and.right", .systemOrange, L("구분선을 화살표 왼쪽에 두세요")) }
                return
            }
            setCollapsed(true)
        }
    }

    func expand() {
        guard toggleItem != nil, isCollapsed else { return }
        visibility?.release()
        visibility = nil
        setCollapsed(false)
        scheduleAutoHide()
    }

    private func setCollapsed(_ collapsed: Bool) {
        autoHideWork?.cancel()
        autoHideWork = nil
        isCollapsed = collapsed
        guard let toggle = toggleItem?.button else { return }
        let symbol = collapsed ? "chevron.left" : "chevron.right"
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: L("메뉴 막대 아이콘 숨기기·보이기"))?
            .withSymbolConfiguration(.init(pointSize: 12, weight: .semibold))
        image?.isTemplate = true
        toggle.image = image
        guard let separator = separatorItem else { return }
        if collapsed {
            separator.button?.image = nil
            separator.length = Self.collapsedLength
        } else {
            separator.length = NSStatusItem.variableLength
            separator.button?.image = Self.separatorImage
        }
    }

    private func notice(_ symbol: String, _ tint: NSColor, _ text: String) {
        onNotice?(symbol, tint, text)
    }

    // MARK: macOS 27: 허용 목록

    private func collapseNative(manual: Bool) {
        guard !nativeRefused else {
            if manual { notice("exclamationmark.triangle.fill", .systemOrange, L("이 macOS에서는 아이콘 숨기기를 쓸 수 없습니다")) }
            return
        }
        // 응용 프로그램 폴더 밖에서 실행하면 macOS가 이 앱의 화살표까지 숨긴다
        guard Self.isInApplicationsFolder else {
            if manual { notice("folder.fill", .systemOrange, L("응용 프로그램 폴더에서 실행해야 아이콘을 숨길 수 있습니다")) }
            return
        }
        busy = true
        let trusted = isAccessibilityTrusted()
        let arrowDescription = L("메뉴 막대 아이콘 숨기기·보이기")
        let screen = toggleItem?.button?.window?.screen ?? NSScreen.main
        let notchRight = screen?.auxiliaryTopRightArea?.minX
        let ownBundle = Bundle.main.bundleIdentifier ?? ""
        let apps = Self.runningApps()
        Task.detached(priority: .userInitiated) {
            // 아이콘 위치 읽기는 앱마다 응답을 기다리므로 메인 스레드 밖에서 한다
            let inventory = trusted ? MenuBarInventory.read(apps: apps) : nil
            await MainActor.run {
                self.finishCollapse(inventory: inventory, arrowDescription: arrowDescription,
                                    notchRight: notchRight, ownBundle: ownBundle, manual: manual)
            }
        }
    }

    private func finishCollapse(inventory: [MenuBarInventory.Item]?, arrowDescription: String,
                                notchRight: CGFloat?, ownBundle: String, manual: Bool) {
        if let inventory {
            settings.updateHiddenApps(MenuBarInventory.positionalChoices(
                inventory, arrowDescription: arrowDescription, ownBundle: ownBundle, notchRight: notchRight))
        }
        let running = Set(Self.runningApps().map(\.bundleID))
        // 아이콘 목록을 읽었으면 그중 숨길 앱만, 못 읽었으면 실행 중인 숨길 앱 전체를 센다
        let candidates = inventory.map { Set($0.map(\.bundleID)) } ?? running
        guard !settings.hiddenApps.intersection(candidates).isEmpty else {
            busy = false
            if manual {
                if inventory == nil {
                    // 앱이 노치에 "손쉬운 사용 권한 필요"를 띄우고 시스템 설정을 안내한다
                    onNeedsAccessibility?()
                } else {
                    notice("arrow.left", .white, L("숨길 아이콘이 없습니다. ⌘를 누른 채 아이콘을 화살표 왼쪽으로 끌어 두세요"))
                }
            }
            return
        }
        activateNative { [weak self] ok in
            guard let self else { return }
            self.busy = false
            if ok { self.setCollapsed(true) }
        }
    }

    /// 설정에서 숨길 앱을 바꿨을 때. 숨긴 상태면 바로 반영한다.
    func applyHiddenAppChanges() {
        refreshNativeHold()
    }

    /// 숨긴 동안 앱이 새로 켜지면 허용 목록을 다시 만든다 (숨길 앱이 아니면 보이게)
    private func refreshNativeHold() {
        guard isCollapsed, visibility != nil, !busy else { return }
        busy = true
        activateNative { [weak self] _ in self?.busy = false }
    }

    private func activateNative(completion: @escaping (Bool) -> Void) {
        let hidden = settings.hiddenApps
        var allowed = Self.runningApps().map(\.bundleID).filter { !hidden.contains($0) }
        if let own = Bundle.main.bundleIdentifier, !allowed.contains(own) { allowed.append(own) }
        let previous = visibility
        NativeVisibility.activate(allowedBundleIDs: allowed) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let hold):
                previous?.release()
                // 그새 펼쳤으면 바로 푼다
                if self.toggleItem == nil || (!self.isCollapsed && previous != nil) {
                    hold.release()
                    completion(false)
                    return
                }
                self.visibility = hold
                completion(true)
            case .failure(let error):
                if NativeVisibility.isRefusal(error) {
                    self.nativeRefused = true
                    self.notice("exclamationmark.triangle.fill", .systemOrange, L("이 macOS에서는 아이콘 숨기기를 쓸 수 없습니다"))
                } else {
                    NSLog("MenuBarTidy: hiding failed: \(error.localizedDescription)")
                    self.notice("exclamationmark.triangle.fill", .systemOrange, L("아이콘을 숨기지 못했습니다"))
                }
                completion(false)
            }
        }
    }

    static var isInApplicationsFolder: Bool {
        let path = Bundle.main.bundleURL.resolvingSymlinksInPath().path
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return path.hasPrefix("/Applications/") || path.hasPrefix(home + "/Applications/")
    }

    static func runningApps() -> [MenuBarInventory.App] {
        NSWorkspace.shared.runningApplications.compactMap { app in
            app.bundleIdentifier.map { MenuBarInventory.App(pid: app.processIdentifier, bundleID: $0) }
        }
    }

    // MARK: macOS 26: 구분선 늘리기

    private var isValidLegacyPosition: Bool {
        guard let toggle = toggleItem?.button?.window?.frame, let separator = separatorItem?.button?.window?.frame else {
            return false
        }
        if NSApp.userInterfaceLayoutDirection == .rightToLeft {
            return separator.minX >= toggle.maxX - 1
        }
        return separator.maxX <= toggle.minX + 1
    }

    // MARK: 자동 숨김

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
                self.collapse(manual: false)
            }
        }
        autoHideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + .seconds(seconds), execute: work)
    }

    private func retryAutoHide() {
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.autoHideWork = nil
            if self.isPointerInMenuBar { self.retryAutoHide() } else { self.collapse(manual: false) }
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

// MARK: - 메뉴 막대 아이콘 목록 (손쉬운 사용)

enum MenuBarInventory {
    struct App: Sendable {
        let pid: pid_t
        let bundleID: String
    }

    struct Item: Sendable {
        let bundleID: String
        let frame: CGRect
        let label: String
        var role: String = ""

        /// macOS의 « 버튼 (넘치는 아이콘을 넣어 두는 곳). 언어와 상관없이 MenuBarAgent의 유일한 버튼이다.
        var isOverflowButton: Bool { bundleID == "com.apple.MenuBarAgent" && role == kAXButtonRole as String }
    }

    /// 앱마다 메뉴 막대 아이콘(AXExtrasMenuBar)의 위치를 읽는다. 응답이 늦은 앱은 건너뛴다.
    nonisolated static func read(apps: [App]) -> [Item] {
        var items: [Item] = []
        for app in apps {
            let element = AXUIElementCreateApplication(app.pid)
            AXUIElementSetMessagingTimeout(element, 0.25)
            guard let bar = attribute(element, "AXExtrasMenuBar"), CFGetTypeID(bar) == AXUIElementGetTypeID(),
                  let children = attribute(bar as! AXUIElement, kAXChildrenAttribute) as? [AXUIElement] else { continue }
            for child in children {
                var origin = CGPoint.zero, size = CGSize.zero
                if let value = attribute(child, kAXPositionAttribute), CFGetTypeID(value) == AXValueGetTypeID() {
                    AXValueGetValue(value as! AXValue, .cgPoint, &origin)
                }
                if let value = attribute(child, kAXSizeAttribute), CFGetTypeID(value) == AXValueGetTypeID() {
                    AXValueGetValue(value as! AXValue, .cgSize, &size)
                }
                let label = (attribute(child, kAXDescriptionAttribute) as? String)
                    ?? (attribute(child, kAXTitleAttribute) as? String) ?? ""
                let role = attribute(child, kAXRoleAttribute) as? String ?? ""
                items.append(Item(bundleID: app.bundleID, frame: CGRect(origin: origin, size: size), label: label, role: role))
            }
        }
        return items
    }

    private nonisolated static func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value
    }

    /// 아이콘 위치로 앱마다 숨길지(true) 보일지(false) 정한다.
    /// - 화살표를 찾지 못했거나 화살표가 노치 밑이나 « 안에 있으면 아무것도 정하지 않는다.
    /// - 노치 밑이나 « 안에 들어간 아이콘은 « 왼쪽에 겹쳐 놓여 위치를 믿을 수 없으므로 건너뛴다.
    /// - macOS 자체 항목(com.apple.)과 이 앱은 허용 목록과 따로 관리되므로 건너뛴다.
    nonisolated static func positionalChoices(_ items: [Item], arrowDescription: String, ownBundle: String,
                                              notchRight: CGFloat?) -> [String: Bool] {
        guard let arrow = items.first(where: { $0.bundleID == ownBundle && $0.label == arrowDescription })?.frame,
              arrow.width > 0 else { return [:] }
        // 이 선 왼쪽은 보이지 않는 곳 (노치 밑, « 안)
        let overflowEdge = items.filter(\.isOverflowButton).map(\.frame.maxX).max() ?? -.infinity
        let edge = max(notchRight ?? -.infinity, overflowEdge)
        guard arrow.minX >= edge else { return [:] }
        var choices: [String: Bool] = [:]
        for item in items where item.bundleID != ownBundle && !item.bundleID.hasPrefix("com.apple.") {
            guard item.frame.width > 0, item.frame.minX >= edge else { continue }
            let left = item.frame.midX < arrow.minX
            // 한 앱의 아이콘이 화살표 양쪽에 있으면 보이게 둔다
            choices[item.bundleID] = (choices[item.bundleID] ?? true) && left
        }
        return choices
    }

    /// 메뉴 막대에 아이콘이 있는 앱 (설정 목록용). macOS 자체 항목과 이 앱은 뺀다.
    nonisolated static func appsWithIcons(_ items: [Item], ownBundle: String) -> [String] {
        var seen = Set<String>(), result: [String] = []
        for item in items.sorted(by: { $0.frame.minX < $1.frame.minX })
        where item.bundleID != ownBundle && !item.bundleID.hasPrefix("com.apple.") && seen.insert(item.bundleID).inserted {
            result.append(item.bundleID)
        }
        return result
    }
}

// MARK: - macOS 27 메뉴 막대 허용 목록

/// MenuBarClientCore(비공개)의 허용 목록. macOS 27의 시험(평가) 모드가 메뉴 막대를 허용 목록으로
/// 제한할 때 쓰는 기능이다. 허용 목록에 없는 앱의 아이콘이 사라지고, 풀거나 이 프로세스가 끝나면
/// macOS가 알아서 되돌린다. 실행할 때 찾아 쓰므로 macOS가 바뀌어 없어지면 '쓸 수 없음'이 된다.
@MainActor
final class NativeVisibility {
    private static let frameworkPath = "/System/Library/PrivateFrameworks/MenuBarClientCore.framework/MenuBarClientCore"
    private static let configurationClass = "MBAssessmentModeConfiguration"
    private static let assertionClass = "MBAssessmentModeAssertion"
    private static let initSelector = NSSelectorFromString("initWithAllowedSystemItems:allowedBundleIdentifiers:")
    private static let activateSelector = NSSelectorFromString("activateWithConfiguration:completionHandler:")
    private static let invalidateSelector = NSSelectorFromString("invalidate")
    /// macOS 자체 항목(시계, 제어 센터, 입력 소스 등)은 모두 보이게 둔다
    private static let allSystemItems: [NSNumber] = (0..<64).map { NSNumber(value: $0) }

    private var assertion: NSObject?

    private init(assertion: NSObject) {
        self.assertion = assertion
    }

    static let isAvailable: Bool = {
        guard dlopen(frameworkPath, RTLD_NOW | RTLD_LOCAL) != nil,
              let configuration = NSClassFromString(configurationClass) as? NSObject.Type,
              let assertion = NSClassFromString(assertionClass) as? NSObject.Type else { return false }
        return configuration.instancesRespond(to: initSelector)
            && assertion.instancesRespond(to: activateSelector)
            && assertion.instancesRespond(to: invalidateSelector)
    }()

    static func activate(allowedBundleIDs: [String], completion: @escaping (Result<NativeVisibility, Error>) -> Void) {
        guard isAvailable,
              let configurationType = NSClassFromString(configurationClass) as? NSObject.Type,
              let assertionType = NSClassFromString(assertionClass) as? NSObject.Type else {
            completion(.failure(NSError(domain: "MenuBarTidy", code: 1)))
            return
        }
        typealias InitFunction = @convention(c) (Unmanaged<AnyObject>, Selector, NSArray, NSArray) -> Unmanaged<AnyObject>?
        typealias ActivateFunction = @convention(c) (AnyObject, Selector, AnyObject, @escaping @convention(block) (NSError?) -> Void) -> Void
        // [[MBAssessmentModeConfiguration alloc] initWithAllowedSystemItems:… allowedBundleIdentifiers:…]
        // alloc이 돌려준 객체(+1)는 init이 가져가고, init은 새 객체(+1)를 돌려준다.
        guard let initIMP = class_getMethodImplementation(configurationType, initSelector),
              let allocated = (configurationType as AnyObject).perform(NSSelectorFromString("alloc")) else {
            completion(.failure(NSError(domain: "MenuBarTidy", code: 2)))
            return
        }
        // 두 목록 모두 NSArray여야 한다 (프레임워크가 번호로 꺼내 쓴다)
        let initialize = unsafeBitCast(initIMP, to: InitFunction.self)
        guard let configuration = initialize(allocated, initSelector, allSystemItems as NSArray,
                                             allowedBundleIDs as NSArray)?.takeRetainedValue() else {
            completion(.failure(NSError(domain: "MenuBarTidy", code: 2)))
            return
        }
        let assertion = assertionType.init()
        guard let activateIMP = assertion.method(for: activateSelector) else {
            completion(.failure(NSError(domain: "MenuBarTidy", code: 3)))
            return
        }
        let activate = unsafeBitCast(activateIMP, to: ActivateFunction.self)
        activate(assertion, activateSelector, configuration) { error in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    if let error {
                        completion(.failure(error))
                    } else {
                        completion(.success(NativeVisibility(assertion: assertion)))
                    }
                }
            }
        }
    }

    /// 허용 목록을 풀어 숨긴 아이콘을 돌려놓는다
    func release() {
        guard let assertion else { return }
        self.assertion = nil
        if assertion.responds(to: Self.invalidateSelector) {
            assertion.perform(Self.invalidateSelector)
        }
    }

    /// macOS가 이 앱에 허용 목록을 아예 허락하지 않는 경우 (다시 시도해도 소용없음)
    static func isRefusal(_ error: Error) -> Bool {
        let refusals: [(String, Int)] = [
            ("MenuBarClientCore.VisibilityRestrictionError", 1),
            ("MenuBarCore.VisibilityRestrictionXPCServerError", 2),
        ]
        func matches(_ error: NSError, depth: Int) -> Bool {
            if refusals.contains(where: { $0.0 == error.domain && $0.1 == error.code }) { return true }
            guard depth < 4 else { return false }
            var nested: [NSError] = []
            if let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError { nested.append(underlying) }
            if let many = error.userInfo[NSMultipleUnderlyingErrorsKey] as? [NSError] { nested.append(contentsOf: many) }
            return nested.contains { matches($0, depth: depth + 1) }
        }
        return matches(error as NSError, depth: 0)
    }
}
