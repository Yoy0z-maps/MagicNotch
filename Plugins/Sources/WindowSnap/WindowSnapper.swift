import AppKit
import ApplicationServices
import WindowSnapCore

/// 다른 앱의 창을 끌어 화면 가장자리·모서리에 대면 미리보기를 보여 주고, 놓으면 그 칸에 맞춘다.
///
/// 마우스를 누르고 끌기 시작하면 포인터 아래 창을 찾고, 창이 크기는 그대로인 채 움직이면 "창 끌기"로 본다.
/// 글자 선택·파일 끌기·크기 조절처럼 창이 움직이지 않는 끌기는 곧 무시한다.
@MainActor
final class WindowSnapper {
    var isEnabled = false {
        didSet { if isEnabled != oldValue { updateMonitor() } }
    }

    /// 놓았을 때 맞출 창, 앱, 동작, 끌기 전 위치, 화면
    var onSnap: ((AXUIElement, AXUIElement, WindowAction, CGRect, WindowScreen) -> Void)?

    private final class Drag {
        enum Phase { case pending, moving, ignored }
        let start: CGPoint
        var window: AXUIElement?
        var app: AXUIElement?
        var startFrame: CGRect?
        var phase = Phase.pending
        var checks = 0
        var action: WindowAction?
        var screen: WindowScreen?

        init(start: CGPoint) { self.start = start }
    }

    private var monitor: Any?
    private var drag: Drag?
    private let preview = SnapPreviewWindow()

    private func updateMonitor() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        drag = nil
        preview.hide()
        guard isEnabled else { return }
        // 다른 앱에서 일어난 누르기·끌기·놓기만 온다. 끌기는 드물어서 부담이 없다.
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]) { [weak self] event in
            let type = event.type
            MainActor.assumeIsolated { self?.handle(type) }
        }
    }

    private func handle(_ type: NSEvent.EventType) {
        switch type {
        case .leftMouseDown:
            drag = AXIsProcessTrusted() ? Drag(start: WindowScreen.mouseLocation) : nil
        case .leftMouseDragged:
            guard let drag, drag.phase != .ignored else { return }
            if drag.phase == .pending { detect(drag) }
            if drag.phase == .moving { track(drag) }
        case .leftMouseUp:
            finish()
        default:
            break
        }
    }

    /// 창 끌기인지 알아본다
    private func detect(_ drag: Drag) {
        guard let window = drag.window else {
            guard let found = AXWindow.window(at: drag.start), found.pid != getpid(),
                  !AXWindow.isFullScreen(found.window), let frame = AXWindow.frame(of: found.window) else {
                drag.phase = .ignored
                return
            }
            drag.window = found.window
            drag.app = found.app
            drag.startFrame = frame
            return
        }
        guard let start = drag.startFrame, let now = AXWindow.frame(of: window) else {
            drag.phase = .ignored
            return
        }
        if abs(now.width - start.width) > 1 || abs(now.height - start.height) > 1 {
            drag.phase = .ignored   // 크기 조절
        } else if abs(now.minX - start.minX) > 2 || abs(now.minY - start.minY) > 2 {
            drag.phase = .moving
        } else {
            drag.checks += 1
            // 한참 끌어도 창이 그대로면 글자 선택 같은 다른 끌기다
            if drag.checks > 40 { drag.phase = .ignored }
        }
    }

    private func track(_ drag: Drag) {
        let point = WindowScreen.mouseLocation
        let screen = WindowScreen.all.first { $0.frame.insetBy(dx: -1, dy: -1).contains(point) }
        let action = screen.flatMap { SnapZone.action(at: point, screen: $0.frame) }
        guard action != drag.action || screen != drag.screen else { return }
        drag.action = action
        drag.screen = screen
        if let action, let screen, let start = drag.startFrame,
           let goal = WindowLayout.targetFrame(for: action, current: start, visible: screen.visible) {
            preview.show(frame: WindowLayout.flip(goal, primaryHeight: WindowScreen.primaryHeight))
        } else {
            preview.hide()
        }
    }

    private func finish() {
        preview.hide()
        guard let drag else { return }
        self.drag = nil
        guard drag.phase == .moving, let action = drag.action, let screen = drag.screen,
              let window = drag.window, let app = drag.app, let start = drag.startFrame else { return }
        // 앱이 끌기를 마무리한 다음에 옮긴다
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            self?.onSnap?(window, app, action, start, screen)
        }
    }
}

/// 정렬될 자리를 보여 주는 반투명 상자
@MainActor
private final class SnapPreviewWindow {
    private var panel: NSPanel?

    func show(frame: CGRect) {
        let panel = panel ?? makePanel()
        let target = frame.insetBy(dx: 6, dy: 6)
        if panel.isVisible {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.14
                panel.animator().setFrame(target, display: true)
            }
        } else {
            panel.setFrame(target, display: true)
            panel.alphaValue = 0
            panel.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.12
                panel.animator().alphaValue = 1
            }
        }
    }

    func hide() {
        panel?.orderOut(nil)
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false

        let blur = NSVisualEffectView()
        blur.material = .hudWindow
        blur.blendingMode = .behindWindow
        blur.state = .active
        blur.wantsLayer = true
        blur.layer?.cornerRadius = 14
        blur.layer?.masksToBounds = true
        blur.layer?.borderWidth = 2
        blur.layer?.borderColor = NSColor.controlAccentColor.withAlphaComponent(0.85).cgColor
        blur.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.18).cgColor
        panel.contentView = blur
        self.panel = panel
        return panel
    }
}
