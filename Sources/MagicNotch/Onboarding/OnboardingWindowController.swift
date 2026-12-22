import AppKit
import SwiftUI

/// 첫 실행 안내 창. 한 번 끝내거나 건너뛰면 다시 뜨지 않고, 설정 → 정보에서 다시 볼 수 있다.
@MainActor
final class OnboardingWindowController: NSObject, NSWindowDelegate {
    static let shared = OnboardingWindowController()
    private static let completedKey = "onboardingCompleted"

    private var window: NSWindow?
    private var model: OnboardingModel?

    static var isCompleted: Bool { UserDefaults.standard.bool(forKey: completedKey) }

    func show(services: AppServices) {
        if let window {
            NSApp.activate()
            window.makeKeyAndOrderFront(nil)
            return
        }
        let model = OnboardingModel(services: services)
        model.onFinish = { [weak self] in self?.window?.close() }
        let hosting = NSHostingView(rootView: OnboardingView(model: model))
        // 창 크기는 창이 정한다 (창 정렬 단계에서 창이 절반 크기로 바뀌어도 내용이 맞춰지게)
        hosting.sizingOptions = [.minSize]

        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 560),
                              styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.title = String(localized: "Magic Notch 시작하기")
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.contentView = hosting
        window.delegate = self
        window.center()
        self.window = window
        self.model = model

        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        // 끝까지 보든, 건너뛰든, 창을 닫든 다시 띄우지 않는다
        UserDefaults.standard.set(true, forKey: Self.completedKey)
        model?.stop()
        model = nil
        window = nil
    }
}
