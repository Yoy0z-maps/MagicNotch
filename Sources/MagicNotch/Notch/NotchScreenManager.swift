import AppKit
import MagicNotchCore
import SwiftUI

/// 연결된 디스플레이마다 노치 창을 만들고, 마우스·키보드 이벤트를 나눠 준다.
@MainActor
final class NotchScreenManager {
    private let services: AppServices
    private var controllers: [CGDirectDisplayID: NotchWindowController] = [:]
    private var eventMonitors: [Any] = []
    /// 노치 근처에 포인터가 있거나 펼쳐져 있을 때만 켜는 전역 마우스 이동 감시 (updateMoveMonitor)
    private var moveMonitor: Any?
    private var observers: [NSObjectProtocol] = []

    init(services: AppServices) {
        self.services = services
    }

    func start() {
        rebuild()

        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.rebuild() }
        })
        observers.append(center.addObserver(forName: .magicNotchLayoutSettingsChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.rebuild() }
        })

        // 마우스 이동은 손쉬운 사용 권한 없이 전역으로 받을 수 있다.
        // 평소에는 받지 않는다: 마우스가 움직일 때마다 앱이 깨어나기 때문. 노치 창의 추적 영역이
        // 포인터가 근처에 왔다고 알리면 그때 켠다 (updateMoveMonitor).
        // 파일을 끌어올 때는 추적 영역 알림이 오지 않으므로 끌기(drag)는 늘 받는다. 끌기는 드물다.
        if let drag = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDragged], handler: { [weak self] _ in
            MainActor.assumeIsolated {
                self?.mouseMoved(dragging: true)
                self?.updateMoveMonitor()
            }
        }) { eventMonitors.append(drag) }

        if let globalDown = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown], handler: { [weak self] _ in
            MainActor.assumeIsolated {
                DragContent.mouseDown()
                self?.mouseDown()
            }
        }) { eventMonitors.append(globalDown) }

        if let local = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged, .leftMouseDown], handler: { [weak self] event in
            let type = event.type
            MainActor.assumeIsolated {
                if type == .leftMouseDown {
                    DragContent.mouseDown()
                } else {
                    self?.mouseMoved(dragging: type == .leftMouseDragged)
                    self?.updateMoveMonitor()
                }
            }
            return event
        }) { eventMonitors.append(local) }

        if let keys = NSEvent.addLocalMonitorForEvents(matching: [.keyDown], handler: { [weak self] event in
            let handled = MainActor.assumeIsolated { self?.keyDown(event) ?? false }
            return handled ? nil : event
        }) { eventMonitors.append(keys) }
    }

    /// 화면 구성이 바뀌면 창을 다시 맞춘다
    func rebuild() {
        let settings = services.settings
        var screens = NSScreen.screens.filter { $0.hasNotch || settings.showOnDisplaysWithoutNotch }
        if screens.isEmpty, let main = NSScreen.main ?? NSScreen.screens.first {
            screens = [main]
        }

        var alive = Set<CGDirectDisplayID>()
        for screen in screens {
            guard let id = screen.displayID else { continue }
            alive.insert(id)
            if let controller = controllers[id] {
                controller.update(screen: screen)
            } else {
                let controller = NotchWindowController(screen: screen, services: services)
                controller.onTrackingNeedsUpdate = { [weak self] in self?.updateMoveMonitor() }
                controllers[id] = controller
            }
        }
        for (id, controller) in controllers where !alive.contains(id) {
            controller.close()
            controllers[id] = nil
        }
        updateMoveMonitor()
    }

    /// 어느 노치든 정밀 추적이 필요할 때만 전역 마우스 이동 감시를 켠다
    private func updateMoveMonitor() {
        let needed = controllers.values.contains { $0.wantsPreciseTracking }
        if needed, moveMonitor == nil {
            moveMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.mouseMoved(dragging: false)
                    // 감시 처리 중에 감시를 지우지 않도록 다음 차례에 다시 따진다
                    DispatchQueue.main.async { self?.updateMoveMonitor() }
                }
            }
        } else if !needed, let monitor = moveMonitor {
            NSEvent.removeMonitor(monitor)
            moveMonitor = nil
        }
    }

    // MARK: 외부 요청

    /// 마우스가 있는 화면(없으면 메뉴 막대 화면)의 노치
    private var focusedController: NotchWindowController? {
        let mouse = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }),
           let id = screen.displayID, let controller = controllers[id] {
            return controller
        }
        if let id = NSScreen.main?.displayID, let controller = controllers[id] { return controller }
        return controllers.values.first
    }

    func toggle(tab: NotchTab) {
        guard let target = focusedController else { return }
        for controller in controllers.values where controller !== target {
            controller.collapse()
        }
        target.toggle(tab: tab)
    }

    /// 플러그인 화면 열기·닫기 (마우스가 있는 화면의 노치)
    func togglePluginPanel(_ id: String) {
        guard let target = focusedController else { return }
        for controller in controllers.values where controller !== target {
            controller.collapse()
        }
        target.togglePluginPanel(id)
    }

    func showPeek(_ peek: NotchPeek) {
        focusedController?.showPeek(peek)
    }

    func collapseAll() {
        controllers.values.forEach { $0.collapse() }
    }

    // MARK: 이벤트 분배

    private func mouseMoved(dragging: Bool) {
        let point = NSEvent.mouseLocation
        for controller in controllers.values {
            controller.mouseMoved(to: point, dragging: dragging)
        }
    }

    private func mouseDown() {
        let point = NSEvent.mouseLocation
        for controller in controllers.values {
            controller.mouseDown(at: point)
        }
    }

    private func keyDown(_ event: NSEvent) -> Bool {
        guard let controller = controllers.values.first(where: { $0.panel.isKeyWindow }) else { return false }
        return controller.handleKeyDown(event)
    }
}

/// 마우스를 누른 뒤 파일·글자 같은 "내용"을 끌기 시작했는지 알아본다.
/// 끌어서 놓는 내용은 끌기 전용 붙여넣기 보드에 쓰이므로, 누를 때와 지금의 변경 횟수를 비교한다.
/// 창이나 메뉴 막대 아이콘을 끌 때는 이 보드가 바뀌지 않는다.
@MainActor
enum DragContent {
    private static var baseline = NSPasteboard(name: .drag).changeCount

    static func mouseDown() {
        baseline = NSPasteboard(name: .drag).changeCount
    }

    static var isActive: Bool {
        NSPasteboard(name: .drag).changeCount != baseline
    }
}

extension Notification.Name {
    /// 노치가 펼쳐져 어떤 탭을 보여 줬다 (userInfo "tab")
    static let magicNotchDidShowTab = Notification.Name("MagicNotch.didShowTab")
    /// 클립보드에 새 항목을 저장했다
    static let magicNotchDidCaptureClipboard = Notification.Name("MagicNotch.didCaptureClipboard")
    /// 파일 트레이에 파일을 놓았다
    static let magicNotchDidDropToTray = Notification.Name("MagicNotch.didDropToTray")
}

/// 온보딩처럼 노치 동작을 지켜보는 곳에 알린다
@MainActor
enum NotchEvents {
    static func didShow(_ tab: NotchTab) {
        NotificationCenter.default.post(name: .magicNotchDidShowTab, object: nil, userInfo: ["tab": tab.rawValue])
    }
}
