import AppKit
import Carbon.HIToolbox
import WindowSnapCore

/// 창 정렬 기본 단축키 (⌃⌥, 화면 이동은 ⌃⌥⌘). 널리 쓰이는 창 정렬 앱들과 같은 배치다.
struct WindowShortcut {
    let keyCode: Int
    let carbonModifiers: Int
    /// 메뉴에 보일 키 (NSMenuItem.keyEquivalent)
    let keyEquivalent: String
    let modifierFlags: NSEvent.ModifierFlags
    /// 설정 화면에 보일 글자
    let display: String

    private static let controlOption = controlKey | optionKey
    private static let controlOptionCommand = controlKey | optionKey | cmdKey

    private static func make(_ keyCode: Int, _ key: String, _ symbol: String, command: Bool = false) -> WindowShortcut {
        WindowShortcut(
            keyCode: keyCode,
            carbonModifiers: command ? controlOptionCommand : controlOption,
            keyEquivalent: key,
            modifierFlags: command ? [.control, .option, .command] : [.control, .option],
            display: (command ? "⌃⌥⌘" : "⌃⌥") + symbol
        )
    }

    private static func arrow(_ scalar: Int) -> String { String(Character(UnicodeScalar(UInt16(scalar))!)) }

    static func `default`(for action: WindowAction) -> WindowShortcut {
        switch action {
        case .leftHalf: make(kVK_LeftArrow, arrow(NSLeftArrowFunctionKey), "←")
        case .rightHalf: make(kVK_RightArrow, arrow(NSRightArrowFunctionKey), "→")
        case .topHalf: make(kVK_UpArrow, arrow(NSUpArrowFunctionKey), "↑")
        case .bottomHalf: make(kVK_DownArrow, arrow(NSDownArrowFunctionKey), "↓")
        case .topLeft: make(kVK_ANSI_U, "u", "U")
        case .topRight: make(kVK_ANSI_I, "i", "I")
        case .bottomLeft: make(kVK_ANSI_J, "j", "J")
        case .bottomRight: make(kVK_ANSI_K, "k", "K")
        case .leftThird: make(kVK_ANSI_D, "d", "D")
        case .centerThird: make(kVK_ANSI_F, "f", "F")
        case .rightThird: make(kVK_ANSI_G, "g", "G")
        case .leftTwoThirds: make(kVK_ANSI_E, "e", "E")
        case .centerTwoThirds: make(kVK_ANSI_R, "r", "R")
        case .rightTwoThirds: make(kVK_ANSI_T, "t", "T")
        case .nextDisplay: make(kVK_RightArrow, arrow(NSRightArrowFunctionKey), "→", command: true)
        case .previousDisplay: make(kVK_LeftArrow, arrow(NSLeftArrowFunctionKey), "←", command: true)
        case .maximize: make(kVK_Return, "\r", "↩")
        case .center: make(kVK_ANSI_C, "c", "C")
        case .restore: make(kVK_Delete, String(Character(UnicodeScalar(NSBackspaceCharacter)!)), "⌫")
        }
    }
}

extension WindowAction {
    var title: String {
        switch self {
        case .leftHalf: L("왼쪽 절반")
        case .rightHalf: L("오른쪽 절반")
        case .topHalf: L("위쪽 절반")
        case .bottomHalf: L("아래쪽 절반")
        case .topLeft: L("왼쪽 위")
        case .topRight: L("오른쪽 위")
        case .bottomLeft: L("왼쪽 아래")
        case .bottomRight: L("오른쪽 아래")
        case .leftThird: L("왼쪽 3분의 1")
        case .centerThird: L("가운데 3분의 1")
        case .rightThird: L("오른쪽 3분의 1")
        case .leftTwoThirds: L("왼쪽 3분의 2")
        case .centerTwoThirds: L("가운데 3분의 2")
        case .rightTwoThirds: L("오른쪽 3분의 2")
        case .nextDisplay: L("다음 디스플레이")
        case .previousDisplay: L("이전 디스플레이")
        case .maximize: L("최대화")
        case .center: L("가운데로")
        case .restore: L("원래대로")
        }
    }

    var shortcut: WindowShortcut { WindowShortcut.default(for: self) }

    /// 메뉴·설정에 쓰는 작은 그림. 화면 틀 안에 창이 차지할 칸을 칠한다 (템플릿 이미지).
    func icon(size: CGFloat = 16) -> NSImage {
        let symbol: String? = switch self {
        case .nextDisplay: "arrow.right.square"
        case .previousDisplay: "arrow.left.square"
        case .restore: "arrow.uturn.backward.square"
        default: nil
        }
        if let symbol, let image = NSImage(systemSymbolName: symbol, accessibilityDescription: title) {
            let configured = image.withSymbolConfiguration(.init(pointSize: size * 0.85, weight: .regular)) ?? image
            configured.isTemplate = true
            return configured
        }
        let unit = unitRect ?? CGRect(x: 0.2, y: 0.2, width: 0.6, height: 0.6)   // 가운데로
        let image = NSImage(size: NSSize(width: round(size * 1.3), height: size), flipped: true) { rect in
            // 화면 틀은 선으로, 창이 차지할 칸은 칠해서
            let frame = rect.insetBy(dx: 1.5, dy: 2)
            let outline = NSBezierPath(roundedRect: frame, xRadius: 2.5, yRadius: 2.5)
            outline.lineWidth = 1.2
            NSColor.black.setStroke()
            outline.stroke()
            let inner = frame.insetBy(dx: 2, dy: 2)
            let fill = CGRect(x: inner.minX + inner.width * unit.minX, y: inner.minY + inner.height * unit.minY,
                              width: inner.width * unit.width, height: inner.height * unit.height)
            NSColor.black.setFill()
            NSBezierPath(roundedRect: fill.insetBy(dx: unit.width < 1 ? 0.4 : 0, dy: unit.height < 1 ? 0.4 : 0),
                         xRadius: 1, yRadius: 1).fill()
            return true
        }
        image.isTemplate = true
        return image
    }
}

extension WindowAction.Group {
    var title: String {
        switch self {
        case .halves: L("절반")
        case .quarters: L("4분의 1")
        case .thirds: L("3분의 1")
        case .twoThirds: L("3분의 2")
        case .displays: L("디스플레이")
        case .other: L("기타")
        }
    }
}
