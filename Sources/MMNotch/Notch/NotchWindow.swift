import AppKit

/// 노치 창의 레벨. 기본은 메뉴 막대(24)와 상태 막대(25) 위, 팝업 메뉴(101) 바로 아래.
enum NotchWindowLevel: Int {
    /// 평상시: 메뉴 막대·전체 화면 앱 위
    case overlay = 100
    /// 다른 떠 있는 창들과 같은 층
    case floating = 3
    /// 일반 창과 같은 층
    case normal = 0
    /// 일반 창 뒤로 숨김
    case belowNormal = -1

    var nsLevel: NSWindow.Level { NSWindow.Level(rawValue: rawValue) }
}

/// 노치/다이내믹 아일랜드를 그리는 투명 패널. 디스플레이마다 하나.
final class NotchPanel: NSPanel {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false // 그림자는 SwiftUI에서 모양에 맞춰 그린다
        isMovable = false
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true // 검색창 같은 입력 요소를 누를 때만 키 창이 된다
        acceptsMouseMovedEvents = true
        animationBehavior = .none
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        level = NotchWindowLevel.overlay.nsLevel
        // ignoresMouseEvents는 일부러 건드리지 않는다. 기본값이면 창의 투명한 픽셀은 클릭이 뒤로 통과하고,
        // 노치 모양(검정·유리)이 그려진 곳만 클릭을 받는다. true/false로 직접 정하면 이 동작이 꺼진다.
        // 창 크기도 상태에 맞춰 줄인다(NotchWindowController).
    }

    /// 디버그용: 노치 창이 받은 클릭 (화면 좌표)
    var onMouseDown: ((CGPoint) -> Void)?

    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown {
            onMouseDown?(NSEvent.mouseLocation)
        }
        super.sendEvent(event)
    }

    func setLevel(_ notchLevel: NotchWindowLevel) {
        level = notchLevel.nsLevel
    }

    // 테두리 없는 창은 기본적으로 키 창이 될 수 없다 → 검색 입력을 위해 허용
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// 키 상태를 내려놓고, 원래 쓰던 앱이 다시 키 입력을 받게 한다.
    func relinquishKey() {
        guard isKeyWindow else { return }
        orderOut(nil)
        orderFrontRegardless()
    }
}
