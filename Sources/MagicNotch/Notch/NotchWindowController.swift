import AppKit
import OSLog
import SwiftUI

let notchLog = Logger(subsystem: "app.magicnotch", category: "notch")

/// 디스플레이 한 대의 노치 창: 호버 판정, 펼치기/접기, 피크 표시
///
/// 창은 항상 클릭을 받는다(ignoresMouseEvents = false). 대신 창 크기를 상태에 맞춘다:
/// 접힘·피크일 때는 노치 모양 크기(+ 호버 여백), 펼칠 때만 크게. 그래서 노치 위 클릭은 늘 노치가 받고,
/// 노치 밖의 메뉴 막대·앱은 그대로 클릭된다 (여백은 투명해서 클릭이 통과한다).
///
/// 마우스: 창 전체에 추적 영역(NSTrackingArea)을 두어 포인터가 들어오고 나가는 것만 받는다.
/// 포인터가 노치 근처에 있거나 펼쳐져 있을 때만 NotchScreenManager가 전역 마우스 이동 감시를 켠다.
/// 투명한 픽셀 위에서도 추적 영역은 동작한다.
@MainActor
final class NotchWindowController {
    let panel: NotchPanel
    let model: NotchViewModel
    private(set) var screen: NSScreen

    private var expandWork: DispatchWorkItem?
    private var collapseWork: DispatchWorkItem?
    private var peekWork: DispatchWorkItem?
    /// 접는 애니메이션이 끝난 뒤 창을 줄이는 작업
    private var shrinkWork: DispatchWorkItem?
    /// 접힌 뒤 펼친 화면을 떼어 내기
    private var unmountWork: DispatchWorkItem?

    private var settings: AppSettings { model.services.settings }

    /// 접힘·피크 창을 노치 모양보다 넓히는 여백. 호버 판정 영역(hotRect)과 같다.
    static let hoverMarginX: CGFloat = 12
    static let hoverMarginBottom: CGFloat = 4

    private let hoverTracker = HoverTracker()
    /// 포인터가 이 창 위에 있는지 (추적 영역으로 판단)
    private(set) var isPointerInside = false
    /// 전역 마우스 이동 감시가 필요한지 다시 따져 달라는 요청 (NotchScreenManager가 연결)
    var onTrackingNeedsUpdate: (() -> Void)?

    /// 이 노치 때문에 전역 마우스 이동을 받아야 하는지
    var wantsPreciseTracking: Bool {
        isPointerInside || model.state == .expanded || expandWork != nil || collapseWork != nil
    }

    init(screen: NSScreen, services: AppServices) {
        self.screen = screen
        let geometry = NotchGeometry.make(for: screen, settings: services.settings)
        model = NotchViewModel(geometry: geometry, services: services)
        panel = NotchPanel(contentRect: geometry.windowFrame)

        let hosting = NSHostingView(rootView: NotchRootView(model: model))
        hosting.sizingOptions = [] // SwiftUI가 창 크기를 바꾸지 못하게
        hosting.frame = NSRect(origin: .zero, size: geometry.windowFrame.size)
        hosting.autoresizingMask = [.width, .height]
        // 추적 영역은 SwiftUI가 관리하지 않는 바깥 뷰에 단다
        let container = NSView(frame: hosting.frame)
        container.addSubview(hosting)
        container.addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                                 owner: hoverTracker, userInfo: nil))
        panel.contentView = container
        panel.onMouseDown = { [weak self] point in
            guard let self else { return }
            notchLog.debug("panel mouseDown at \(point.x), \(point.y) state=\(String(describing: self.model.state))")
        }

        hoverTracker.onChange = { [weak self] inside in
            guard let self else { return }
            self.isPointerInside = inside
            self.mouseMoved(to: NSEvent.mouseLocation, dragging: false)
            self.onTrackingNeedsUpdate?()
        }

        model.requestCollapse = { [weak self] in self?.collapse() }
        model.requestExpand = { [weak self] tab in self?.expand(tab: tab) }
        model.requestFocus = { [weak self] in self?.panel.makeKeyAndOrderFront(nil) }
        model.requestPluginPanel = { [weak self] id in self?.openPluginPanel(id) }

        fitWindow()
        panel.orderFrontRegardless()
        observeLiveActivity()
    }

    func update(screen: NSScreen) {
        self.screen = screen
        let geometry = NotchGeometry.make(for: screen, settings: settings)
        guard geometry != model.geometry else { return }
        model.geometry = geometry
        fitWindow()
    }

    // MARK: 창 크기

    /// 접힘·피크 상태의 창: 지금 모양 크기 + 위쪽 여백 + 호버 여백(양옆·아래, 투명)
    private func compactFrame(for size: CGSize) -> NSRect {
        let g = model.geometry
        let height = size.height + g.topOffset + Self.hoverMarginBottom
        return NSRect(x: (g.screenFrame.midX - size.width / 2 - Self.hoverMarginX).rounded(.down),
                      y: g.screenFrame.maxY - height,
                      width: (size.width + Self.hoverMarginX * 2).rounded(.up), height: height)
    }

    /// 상태에 맞게 창 크기를 맞춘다. `minimum`이 주어지면 그보다 작아지지 않게(애니메이션 중 잘림 방지).
    private func fitWindow(minimum: CGSize? = nil) {
        shrinkWork?.cancel()
        shrinkWork = nil
        let frame: NSRect
        if model.state == .expanded {
            frame = model.geometry.windowFrame
        } else {
            var size = model.currentSize
            if let minimum {
                size = CGSize(width: max(size.width, minimum.width), height: max(size.height, minimum.height))
            }
            frame = compactFrame(for: size)
        }
        if panel.frame != frame {
            setPanelFrame(frame)
        }
    }

    /// 창 크기를 바꾸고 SwiftUI 배치를 바로 맞춘다.
    /// 바로 맞추지 않으면 바로 뒤의 withAnimation에 창 크기 변화가 섞여서, 노치가 큰 창의
    /// 왼쪽 끝에서 출발해 가운데로 미끄러지며 커진다 (가운데에서 양옆으로 펼쳐지지 않음).
    private func setPanelFrame(_ frame: NSRect) {
        panel.setFrame(frame, display: true)
        panel.contentView?.layoutSubtreeIfNeeded()
    }

    /// 접히는 애니메이션이 끝난 뒤 창을 줄인다
    private func shrinkAfterAnimation() {
        shrinkWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.model.state != .expanded else { return }
            self.fitWindow()
        }
        shrinkWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55, execute: work)
    }

    /// 재생 중 표시·플러그인 표시가 켜지고 꺼질 때 창 크기를 따라가게
    private func observeLiveActivity() {
        let wing = model.collapsedWing
        withObservationTracking {
            _ = model.collapsedWing
        } onChange: { [weak self] in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self else { return }
                    if self.model.state == .collapsed {
                        if self.model.collapsedWing > wing {
                            self.fitWindow()
                        } else if self.model.collapsedWing < wing {
                            // 줄어드는 애니메이션이 잘리지 않도록 잠시 큰 창 유지
                            self.shrinkAfterAnimation()
                        }
                    }
                    self.observeLiveActivity()
                }
            }
        }
    }

    func close() {
        panel.orderOut(nil)
        panel.close()
    }

    var isExpanded: Bool { model.state == .expanded }

    // MARK: 마우스

    /// 마우스가 반응하는 영역 (화면 좌표)
    private var hotRect: CGRect {
        let g = model.geometry
        switch model.state {
        case .collapsed, .peek:
            // 화면 맨 위 가장자리까지 포함해서 넉넉하게 (창의 호버 여백과 같은 크기)
            var rect = g.rect(for: model.currentSize).insetBy(dx: -Self.hoverMarginX, dy: -Self.hoverMarginBottom)
            rect.size.height += g.topOffset + 4
            return rect
        case .expanded:
            return g.rect(for: g.expandedSize).insetBy(dx: -10, dy: -10)
        }
    }

    func mouseMoved(to point: CGPoint, dragging: Bool) {
        let inside = hotRect.contains(point)
        switch model.state {
        case .collapsed, .peek:
            if inside, wantsExpand(dragging: dragging) {
                scheduleExpand(delay: dragging ? 0.05 : settings.hoverDelay)
            } else {
                cancelExpand()
            }
        case .expanded:
            if inside {
                cancelCollapse()
            } else if shouldStayOpen == false {
                scheduleCollapse(after: dragging ? 0.6 : 0.3)
            }
        }
    }

    /// 마우스 버튼을 누른 채 지나갈 때(창 끌기, ⌘로 메뉴 막대 아이콘 옮기기, 글자 선택)는 펼치지 않는다.
    /// 파일·글자 같은 내용을 끌어올 때만 펼쳐서 트레이에 놓을 수 있게 한다.
    private func wantsExpand(dragging: Bool) -> Bool {
        if dragging || NSEvent.pressedMouseButtons & 1 != 0 {
            return DragContent.isActive
        }
        return settings.hoverToExpand
    }

    /// 다른 앱 쪽을 클릭했을 때 (전역 모니터). 노치 위 클릭은 노치 창이 직접 받으므로 여기 오지 않는다.
    func mouseDown(at point: CGPoint) {
        if model.state == .expanded, !hotRect.contains(point), !model.keepOpen {
            collapse()
        }
    }

    private var shouldStayOpen: Bool {
        model.keepOpen || model.openedByKeyboard || model.isDropTargeted || model.clipboardState.editingTagsFor != nil
            || (model.pluginPanelID != nil && model.pluginContext.keepsOpen)
    }

    private func scheduleExpand(delay: TimeInterval) {
        guard expandWork == nil else { return }
        let work = DispatchWorkItem { [weak self] in
            self?.expandWork = nil
            self?.expand()
        }
        expandWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func cancelExpand() {
        expandWork?.cancel()
        expandWork = nil
    }

    private func scheduleCollapse(after delay: TimeInterval) {
        guard collapseWork == nil else { return }
        let work = DispatchWorkItem { [weak self] in
            self?.collapseWork = nil
            self?.collapse()
        }
        collapseWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func cancelCollapse() {
        collapseWork?.cancel()
        collapseWork = nil
    }

    // MARK: 상태 전환

    /// 피크·접힌 노치 옆 표시가 옆으로 늘어날 때만 쓰는 반동 있는 스프링
    static let spring = Animation.spring(response: 0.42, dampingFraction: 0.78)
    /// 펼칠 때와 줄어들 때는 반동이 없어야 한다. 목표 크기를 넘었다가 돌아오는 동안, 펼칠 때는 노치 윗변이
    /// 화면 끝에서 잠깐 떨어지고, 줄어들 때는 하드웨어 노치보다 작아졌다가 다시 커진다.
    static let steadySpring = Animation.spring(response: 0.36, dampingFraction: 1)

    func expand(tab: NotchTab? = nil, byKeyboard: Bool = false) {
        cancelExpand()
        cancelCollapse()
        peekWork?.cancel()
        if let tab { model.showTab(tab) }
        if byKeyboard { model.openedByKeyboard = true }
        let wasExpanded = model.state == .expanded
        if model.state != .expanded {
            // 마우스를 올려 새로 펼칠 때는 탭으로 시작한다 (플러그인 화면은 버튼·단축키로 연다)
            if tab == nil, !byKeyboard { model.pluginPanelID = nil }
            notchLog.debug("expand (keyboard: \(byKeyboard))")
            // 펼친 화면을 투명하게 먼저 붙이고, 창을 먼저 키운 뒤 모양을 애니메이션
            unmountWork?.cancel()
            unmountWork = nil
            model.expandedContentMounted = true
            setPanelFrame(model.geometry.windowFrame)
            shrinkWork?.cancel()
            withAnimation(Self.steadySpring) {
                model.state = .expanded
                model.peek = nil
            }
        }
        if byKeyboard {
            panel.makeKeyAndOrderFront(nil)
            model.clipboardState.focusRequest += 1
        }
        if !wasExpanded || tab != nil {
            NotchEvents.didShow(model.tab)
        }
        onTrackingNeedsUpdate?()
    }

    func collapse() {
        cancelExpand()
        cancelCollapse()
        guard model.state != .collapsed else { return }
        model.openedByKeyboard = false
        model.keepOpen = false
        model.pluginContext.keepsOpen = false
        model.clipboardState.editingTagsFor = nil
        model.clipboardState.selectedIndex = 0
        panel.relinquishKey()
        notchLog.debug("collapse")
        withAnimation(Self.steadySpring) {
            model.state = .collapsed
            model.peek = nil
        }
        shrinkAfterAnimation()
        unmountExpandedContentLater()
        onTrackingNeedsUpdate?()
    }

    /// 접는 애니메이션이 끝나면 펼친 화면을 애니메이션 없이 떼어 낸다.
    /// (창 줄이기와 따로 둔다: 창 줄이기는 접힌 노치 옆 표시가 바뀔 때 취소될 수 있다)
    private func unmountExpandedContentLater() {
        unmountWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.unmountWork = nil
            guard self.model.state != .expanded, self.model.expandedContentMounted else { return }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { self.model.expandedContentMounted = false }
        }
        unmountWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8, execute: work)
    }

    func toggle(tab: NotchTab) {
        if model.state == .expanded, model.tab == tab, model.pluginPanelID == nil {
            collapse()
        } else {
            expand(tab: tab, byKeyboard: true)
        }
    }

    /// 플러그인 화면 열기·닫기 (플러그인의 단축키 등)
    func togglePluginPanel(_ id: String) {
        if model.state == .expanded, model.pluginPanelID == id {
            collapse()
            return
        }
        expand(byKeyboard: true)
        model.pluginPanelID = id
        panel.makeKeyAndOrderFront(nil)
    }

    /// 노치를 펼치고 플러그인 화면을 보인다 (접힌 노치 옆 플러그인 표시를 눌렀을 때)
    func openPluginPanel(_ id: String) {
        expand()
        model.pluginPanelID = id
        panel.makeKeyAndOrderFront(nil)
    }

    /// 노치 양옆에 잠깐 띄운다. 펼쳐져 있으면 위쪽 막대에 작게 띄운다.
    /// 같은 종류(예: 볼륨)가 이어서 오면 다시 튀어나오지 않고 내용만 바꾼다.
    func showPeek(_ peek: NotchPeek, duration: TimeInterval = 1.6) {
        peekWork?.cancel()
        switch model.state {
        case .expanded:
            withAnimation(.easeOut(duration: 0.15)) { model.peek = peek }
        case .peek where model.peek?.kind == peek.kind:
            withAnimation(.easeOut(duration: 0.12)) { model.peek = peek }
        case .peek, .collapsed:
            fitWindow(minimum: model.geometry.peekSize)
            withAnimation(Self.spring) {
                model.peek = peek
                model.state = .peek
            }
        }
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            switch self.model.state {
            case .peek:
                withAnimation(Self.steadySpring) {
                    self.model.state = .collapsed
                    self.model.peek = nil
                }
                self.shrinkAfterAnimation()
            case .expanded:
                withAnimation(.easeOut(duration: 0.2)) { self.model.peek = nil }
            case .collapsed:
                break
            }
        }
        peekWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: work)
    }

    // MARK: 키보드 (패널이 키 창일 때만 호출됨)

    /// 처리했으면 true
    func handleKeyDown(_ event: NSEvent) -> Bool {
        guard model.state == .expanded else { return false }
        let state = model.clipboardState

        if event.keyCode == 53 { // esc
            if state.editingTagsFor != nil {
                state.editingTagsFor = nil
            } else if model.pluginPanelID == nil, model.tab == .clipboard, !state.query.isEmpty {
                state.query = ""
            } else {
                collapse()
            }
            return true
        }
        // 플러그인 화면(메모 등)을 보여 주는 동안은 클립보드 단축키를 쓰지 않는다 (글 입력)
        guard model.pluginPanelID == nil, model.tab == .clipboard, state.editingTagsFor == nil else { return false }

        let results = model.services.clipboard.results(query: state.query, filter: state.filter)
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

        // ⌘1 ~ ⌘9 빠른 붙여넣기
        if flags == .command, let chars = event.charactersIgnoringModifiers,
           let digit = Int(chars), (1...9).contains(digit) {
            if digit <= results.count { model.choose(results[digit - 1]) }
            return true
        }

        switch event.keyCode {
        case 125: // ↓
            state.selectedIndex = min(state.selectedIndex + 1, max(0, results.count - 1))
            return true
        case 126: // ↑
            state.selectedIndex = max(state.selectedIndex - 1, 0)
            return true
        case 36, 76: // return, enter — ⇧ 누르면 서식 없이
            if results.indices.contains(state.selectedIndex) {
                model.choose(results[state.selectedIndex], plainTextOnly: flags.contains(.shift))
            }
            return true
        default:
            return false
        }
    }
}

/// 추적 영역의 주인: 포인터가 창에 들어오고 나가는 것만 알린다
private final class HoverTracker: NSResponder {
    var onChange: ((Bool) -> Void)?
    override func mouseEntered(with event: NSEvent) { onChange?(true) }
    override func mouseExited(with event: NSEvent) { onChange?(false) }
}
