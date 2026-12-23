import AppKit
import Carbon.HIToolbox
import MagicNotchKit

/// macOS 단축키 하나 (이름과 시스템 설정의 분류)
struct SystemShortcut: Equatable {
    let name: String
    let category: String?
}

/// macOS가 지금 쓰는 단축키(시스템 설정 → 키보드 → 키보드 단축키)와 겹치는지 본다.
///
/// - 켜져 있는 조합: `CopySymbolicHotKeys` (macOS가 지금 쓰는 값. 사용자가 바꾼 것·끈 것이 반영된다)
/// - 이름: 키보드 설정 확장의 기본 단축키 표(`DefaultShortcutsTable.xml`)에서 번호를 찾고,
///   macOS가 함께 넣어 둔 번역표(`DefaultShortcutsTable.loctable`)에서 앱 언어로 읽는다.
///   표를 찾지 못하면(macOS가 바뀐 경우) "macOS 시스템 단축키"라고만 보인다.
@MainActor
enum SystemShortcuts {
    private static let keyboardSettings = URL(filePath: "/System/Library/ExtensionKit/Extensions/KeyboardSettings.appex/Contents/Resources")

    /// 이 조합을 macOS가 쓰고 있으면 그 단축키
    static func conflict(for combo: KeyCombo, active: Set<KeyCombo>? = nil) -> SystemShortcut? {
        guard (active ?? activeCombos()).contains(combo) else { return nil }
        return name(for: combo) ?? SystemShortcut(name: String(localized: "macOS 시스템 단축키"), category: nil)
    }

    /// 시스템 설정의 키보드 단축키 화면을 연다
    static func openKeyboardShortcuts() {
        let urls = ["x-apple.systempreferences:com.apple.Keyboard-Settings.extension?Shortcuts",
                    "x-apple.systempreferences:com.apple.Keyboard-Settings.extension"]
        for string in urls {
            if let url = URL(string: string), NSWorkspace.shared.open(url) { return }
        }
    }

    // MARK: 켜져 있는 조합

    static func activeCombos() -> Set<KeyCombo> {
        var array: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&array) == noErr,
              let list = array?.takeRetainedValue() as? [[String: Any]] else { return [] }
        var combos = Set<KeyCombo>()
        for entry in list {
            guard (entry[kHISymbolicHotKeyEnabled as String] as? Bool) == true,
                  let code = entry[kHISymbolicHotKeyCode as String] as? Int, code != 0xFFFF,
                  let modifiers = entry[kHISymbolicHotKeyModifiers as String] as? Int else { continue }
            combos.insert(KeyCombo(keyCode: code, modifiers: modifiers))
        }
        return combos
    }

    // MARK: 이름

    private struct Entry {
        let id: Int
        let nameKey: String
        let categoryKey: String?
        let defaultCombo: KeyCombo?
    }

    private static let entries: [Entry] = loadEntries()
    private static let names: [String: String] = loadNames()

    private static func name(for combo: KeyCombo) -> SystemShortcut? {
        let overrides = CFPreferencesCopyAppValue("AppleSymbolicHotKeys" as CFString,
                                                  "com.apple.symbolichotkeys" as CFString) as? [String: Any] ?? [:]
        func current(_ entry: Entry) -> (combo: KeyCombo?, enabled: Bool) {
            guard let value = overrides[String(entry.id)] as? [String: Any] else { return (entry.defaultCombo, true) }
            let enabled = (value["enabled"] as? Bool) ?? ((value["enabled"] as? Int) ?? 1 != 0)
            guard let parameters = (value["value"] as? [String: Any])?["parameters"] as? [Int], parameters.count >= 3,
                  parameters[1] != 0xFFFF else { return (nil, enabled) }
            let flags = NSEvent.ModifierFlags(rawValue: UInt(parameters[2]))
            return (KeyCombo(keyCode: parameters[1], flags: flags), enabled)
        }
        let matches = entries.filter { current($0).combo == combo }
        guard let entry = matches.first(where: { current($0).enabled }) ?? matches.first else { return nil }
        return SystemShortcut(name: localized(entry.nameKey), category: entry.categoryKey.map(localized))
    }

    private static func localized(_ key: String) -> String { names[key] ?? key }

    private static func loadEntries() -> [Entry] {
        let url = keyboardSettings.appending(path: "en.lproj/DefaultShortcutsTable.xml")
        guard let data = try? Data(contentsOf: url),
              let root = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [[String: Any]] else { return [] }
        var result: [Entry] = []
        func strip(_ text: String?) -> String? {
            guard let text else { return nil }
            return text.replacingOccurrences(of: "DO_NOT_LOCALIZE: ", with: "")
        }
        func walk(_ node: [String: Any], category: String?) {
            if let name = strip(node["name"] as? String) {
                let key = node["key"] as? Int
                let modifier = node["modifier"] as? Int ?? 0
                let combo = (key == nil || key == 0xFFFF) ? nil
                    : KeyCombo(keyCode: key!, flags: NSEvent.ModifierFlags(rawValue: UInt(modifier)))
                for idKey in ["sybmolichotkey", "slow_sybmolichotkey", "prefs_sybmolichotkey"] {
                    if let id = node[idKey] as? Int {
                        result.append(Entry(id: id, nameKey: name, categoryKey: category, defaultCombo: combo))
                    }
                }
            }
            for child in node["elements"] as? [[String: Any]] ?? [] { walk(child, category: category) }
        }
        for category in root { walk(category, category: strip(category["name"] as? String)) }
        return result
    }

    /// 앱 화면 언어와 같은 언어의 macOS 단축키 이름
    private static func loadNames() -> [String: String] {
        let url = keyboardSettings.appending(path: "DefaultShortcutsTable.loctable")
        guard let data = try? Data(contentsOf: url),
              let root = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return [:] }
        func table(_ language: String) -> [String: String]? {
            guard let entries = root[language] as? [String: Any] else { return nil }
            return entries.compactMapValues { $0 as? String }
        }
        let language = Bundle.main.preferredLocalizations.first ?? "en"
        let mapped: String = switch language {
        case "zh-Hans": "zh_CN"
        case "zh-Hant": "zh_TW"
        default: language.replacingOccurrences(of: "-", with: "_")
        }
        return table(mapped) ?? table(String(mapped.prefix(2))) ?? table("en") ?? [:]
    }

    #if DEBUG
    /// 점검용: 표를 읽었는지
    static var debugEntryCount: Int { entries.count }
    static var debugNameCount: Int { names.count }
    #endif
}
