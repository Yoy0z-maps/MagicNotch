import AppKit
import Carbon.HIToolbox

/// 키 조합. 수정키는 Carbon 값(`cmdKey | shiftKey` 등)이다. (Magic Notch 1.3.0부터)
public struct KeyCombo: Codable, Hashable, Sendable {
    /// `kVK_*` 가상 키 코드
    public var keyCode: Int
    /// `cmdKey`, `shiftKey`, `optionKey`, `controlKey`의 조합
    public var modifiers: Int

    public init(keyCode: Int, modifiers: Int) {
        self.keyCode = keyCode
        self.modifiers = modifiers & Self.modifierMask
    }

    /// 키보드 이벤트의 수정키로 만든다
    public init(keyCode: Int, flags: NSEvent.ModifierFlags) {
        var modifiers = 0
        if flags.contains(.command) { modifiers |= cmdKey }
        if flags.contains(.shift) { modifiers |= shiftKey }
        if flags.contains(.option) { modifiers |= optionKey }
        if flags.contains(.control) { modifiers |= controlKey }
        self.init(keyCode: keyCode, modifiers: modifiers)
    }

    /// 메뉴 항목 등에 쓰는 수정키
    public var modifierFlags: NSEvent.ModifierFlags {
        var flags: NSEvent.ModifierFlags = []
        if modifiers & cmdKey != 0 { flags.insert(.command) }
        if modifiers & shiftKey != 0 { flags.insert(.shift) }
        if modifiers & optionKey != 0 { flags.insert(.option) }
        if modifiers & controlKey != 0 { flags.insert(.control) }
        return flags
    }

    /// 단축키에 쓰는 네 수정키만 남기는 마스크
    public static let modifierMask = cmdKey | shiftKey | optionKey | controlKey

    /// "⌃⌥⇧⌘N" 같은 표시 (macOS 메뉴와 같은 순서)
    @MainActor
    public var displayString: String {
        Self.modifierSymbols(modifiers) + Self.keyName(keyCode)
    }

    /// 수정키 기호만 ("⌃⌥⇧⌘")
    public static func modifierSymbols(_ modifiers: Int) -> String {
        var text = ""
        if modifiers & controlKey != 0 { text += "⌃" }
        if modifiers & optionKey != 0 { text += "⌥" }
        if modifiers & shiftKey != 0 { text += "⇧" }
        if modifiers & cmdKey != 0 { text += "⌘" }
        return text
    }

    /// 키 이름. 글자 키는 지금 키보드 배열(영문 배열)에서 읽는다.
    @MainActor
    public static func keyName(_ keyCode: Int) -> String {
        if let special = specialKeyNames[keyCode] { return special }
        if let character = character(for: keyCode) { return character.uppercased() }
        return "#\(keyCode)"
    }

    private static let specialKeyNames: [Int: String] = [
        kVK_Return: "↩", kVK_Tab: "⇥", kVK_Space: "Space", kVK_Delete: "⌫", kVK_ForwardDelete: "⌦",
        kVK_Escape: "⎋", kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟", kVK_Help: "Help",
        kVK_ANSI_KeypadEnter: "⌤", kVK_ANSI_KeypadClear: "⌧",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
        kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
        kVK_F13: "F13", kVK_F14: "F14", kVK_F15: "F15", kVK_F16: "F16", kVK_F17: "F17",
        kVK_F18: "F18", kVK_F19: "F19", kVK_F20: "F20",
    ]

    /// 기능 키(F1–F20)인지. 기능 키는 수정키 없이도 단축키로 쓸 수 있다.
    public static func isFunctionKey(_ keyCode: Int) -> Bool {
        [kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
         kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20].contains(keyCode)
    }

    @MainActor
    private static func character(for keyCode: Int) -> String? {
        // 한국어·일본어 입력기는 글자 배열이 없어서, 영문 배열(ASCII)로 읽는다
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue() as Data
        return data.withUnsafeBytes { raw -> String? in
            guard let layout = raw.baseAddress?.assumingMemoryBound(to: UCKeyboardLayout.self) else { return nil }
            var deadKeys: UInt32 = 0
            var length = 0
            var chars = [UniChar](repeating: 0, count: 4)
            let status = UCKeyTranslate(layout, UInt16(keyCode), UInt16(kUCKeyActionDisplay), 0,
                                        UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysBit),
                                        &deadKeys, chars.count, &length, &chars)
            guard status == noErr, length > 0 else { return nil }
            let text = String(utf16CodeUnits: chars, count: length).trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? nil : text
        }
    }
}

/// 플러그인이 앱에 맡기는 단축키 (Magic Notch 1.3.0부터).
/// 사용자는 설정 → 단축키에서 조합을 바꾸거나 끄고, 앱은 macOS·다른 앱의 단축키와 겹치는지 알려 준다.
public struct PluginShortcut: Sendable {
    /// 플러그인 ID이거나 "플러그인 ID."으로 시작한다 (예: "memo.open")
    public var id: String
    /// 설정에 보이는 이름 (지역화한 글)
    public var title: String
    /// 처음 조합. 없으면 사용자가 정할 때까지 꺼져 있다.
    public var defaultCombo: KeyCombo?

    public init(id: String, title: String, defaultCombo: KeyCombo?) {
        self.id = id
        self.title = title
        self.defaultCombo = defaultCombo
    }
}

/// 사용자가 단축키를 바꿨을 때 앱이 보내는 알림 (플러그인 설정 화면의 조합 표시를 다시 그릴 때)
public enum ShortcutEvents {
    public static let didChange = Notification.Name("MagicNotch.shortcutsDidChange")
}
