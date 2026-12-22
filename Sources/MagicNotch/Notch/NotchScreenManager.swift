import AppKit
import MagicNotchCore
import SwiftUI

/// 연결된 디스플레이마다 노치 창을 만들고, 마우스·키보드 이벤트를 나눠 준다.
@MainActor
final class NotchScreenManager {
    private let services: AppServices
    private var controllers: [CGDirectDisplayID: NotchWindowController] = [:]
    private var eventMonitors: [Any] = []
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

        // 마우스 이동은 손쉬운 사용 권한 없이 전역으로 받을 수 있다
        if let global = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged], handler: { [weak self] event in
            let dragging = event.type == .leftMouseDragged
            MainActor.assumeIsolated { self?.mouseMoved(dragging: dragging) }
        }) { eventMonitors.append(global) }

        if let globalDown = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown], handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.mouseDown() }
        }) { eventMonitors.append(globalDown) }

        if let local = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged], handler: { [weak self] event in
            let dragging = event.type == .leftMouseDragged
            MainActor.assumeIsolated { self?.mouseMoved(dragging: dragging) }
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
                controllers[id] = NotchWindowController(screen: screen, services: services)
            }
        }
        for (id, controller) in controllers where !alive.contains(id) {
            controller.close()
            controllers[id] = nil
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
