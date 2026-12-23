import Carbon.HIToolbox

/// 사용자가 고른 단축키 조합을 쓸 수 있는지 판단한다 (UI와 무관해서 테스트한다).
/// 수정키는 Carbon 값(`cmdKey | shiftKey` 등).
public enum ShortcutRules {
    public enum Verdict: Equatable {
        /// 쓸 수 있다
        case ok
        /// ⌘·⌥·⌃ 중 하나가 있어야 한다 (기능 키 F1–F20은 없어도 된다)
        case needsModifier
        /// macOS가 꼭 쓰는 조합이라 고를 수 없다 (⌘Q, ⌘Tab 등)
        case reserved
        /// 쓸 수는 있지만, 모든 앱에서 그 앱의 단축키(⌘C 등) 대신 이 기능이 실행된다
        case commonAppShortcut
    }

    private static let command = cmdKey, shift = shiftKey, option = optionKey, control = controlKey
    private static let mask = cmdKey | shiftKey | optionKey | controlKey

    /// macOS가 쓰는 고정 단축키 (시스템 설정에서 바꿀 수 없다)
    private static let reservedCombos: Set<[Int]> = [
        [kVK_ANSI_Q, cmdKey], [kVK_ANSI_W, cmdKey], [kVK_ANSI_H, cmdKey], [kVK_ANSI_M, cmdKey],
        [kVK_Tab, cmdKey], [kVK_Tab, cmdKey | shiftKey], [kVK_ANSI_Grave, cmdKey], [kVK_ANSI_Grave, cmdKey | shiftKey],
        [kVK_Escape, cmdKey | optionKey],                    // 강제 종료
        [kVK_ANSI_Q, cmdKey | controlKey],                   // 화면 잠금
        [kVK_ANSI_Q, cmdKey | shiftKey],                     // 로그아웃
        [kVK_ANSI_Q, cmdKey | shiftKey | optionKey],
        [kVK_Space, cmdKey | controlKey],                    // 이모티콘과 기호
    ]

    public static func check(keyCode: Int, modifiers rawModifiers: Int, isFunctionKey: Bool) -> Verdict {
        let modifiers = rawModifiers & mask
        if modifiers & (command | option | control) == 0, !isFunctionKey { return .needsModifier }
        if reservedCombos.contains([keyCode, modifiers]) { return .reserved }
        if modifiers == command { return .commonAppShortcut }
        return .ok
    }
}
