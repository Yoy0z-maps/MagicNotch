#if DEBUG
import AppKit
import Carbon.HIToolbox
import MagicNotchKit

/// 개발용 점검 (`--shortcut-check`): 단축키 저장·검사·macOS 단축키 이름 찾기를 확인한다.
/// 임시 설정 영역만 쓰고, 등록하는 조합은 아무도 쓰지 않는 ⌃⌥⇧⌘F18·F19뿐이다 (잠깐만 등록했다 내린다).
@MainActor
enum ShortcutCheck {
    static func run() -> Int32 {
        let suite = "app.magicnotch.shortcutcheck"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        var failures = 0
        func expect(_ ok: Bool, _ text: String) {
            print(ok ? "  ✓ \(text)" : "  ✗ \(text)")
            if !ok { failures += 1 }
        }

        print("■ macOS 단축키")
        expect(SystemShortcuts.debugEntryCount > 50, "기본 단축키 표 \(SystemShortcuts.debugEntryCount)개")
        expect(SystemShortcuts.debugNameCount > 50, "앱 언어의 이름 \(SystemShortcuts.debugNameCount)개")
        let active = SystemShortcuts.activeCombos()
        expect(!active.isEmpty, "켜져 있는 macOS 단축키 \(active.count)개")
        let screenshot = KeyCombo(keyCode: kVK_ANSI_3, modifiers: cmdKey | shiftKey)
        if active.contains(screenshot) {
            let found = SystemShortcuts.conflict(for: screenshot)
            expect(found != nil && found?.name != "macOS 시스템 단축키",
                   "⇧⌘3 → \(found?.name ?? "-") (\(found?.category ?? "-"))")
        } else {
            print("  - ⇧⌘3이 이 Mac에서 꺼져 있어 이름 찾기는 건너뜀")
        }
        let unused = KeyCombo(keyCode: kVK_F19, modifiers: cmdKey | shiftKey | optionKey | controlKey)
        expect(SystemShortcuts.conflict(for: unused) == nil, "⌃⌥⇧⌘F19는 겹치지 않음")
        for combo in active.prefix(400) where SystemShortcuts.conflict(for: combo) == nil {
            expect(false, "켜져 있는데 찾지 못함: \(combo.displayString)")
        }

        print("■ 단축키 관리")
        let center = ShortcutCenter(defaults: defaults)
        let f18 = KeyCombo(keyCode: kVK_F18, modifiers: cmdKey | shiftKey | optionKey | controlKey)
        var fired = 0
        center.define(.init(id: "check.a", title: "A", group: .app, defaultCombo: unused) { fired += 1 })
        center.define(.init(id: "plug.b", title: "B", group: .plugin("plug"), defaultCombo: nil) {})
        center.flush()
        expect(center.combo(for: "check.a") == unused && center.isDefault("check.a"), "처음 조합 \(unused.displayString)")
        expect(center.problems["check.a"] == nil, "등록 문제 없음 (\(String(describing: center.problems["check.a"])))")
        center.set(f18, for: "check.a")
        expect(center.combo(for: "check.a") == f18 && !center.isDefault("check.a"), "바꾼 조합 저장 \(f18.displayString)")
        expect(ShortcutCenter(defaults: defaults).combo(for: "check.a") == f18, "다시 실행해도 바꾼 조합 유지")
        expect(center.validate(f18, for: "plug.b") != nil, "다른 항목과 겹치면 거부: \(center.validate(f18, for: "plug.b") ?? "-")")
        expect(center.validate(KeyCombo(keyCode: kVK_ANSI_Q, modifiers: cmdKey), for: "plug.b") != nil, "⌘Q 거부")
        expect(center.validate(KeyCombo(keyCode: kVK_ANSI_K, modifiers: shiftKey), for: "plug.b") != nil, "⇧K 거부")
        expect(center.validate(KeyCombo(keyCode: kVK_ANSI_K, modifiers: controlKey | optionKey), for: "plug.b") == nil, "⌃⌥K 허용")
        center.set(nil, for: "check.a")
        expect(center.combo(for: "check.a") == nil, "끄기")
        center.reset("check.a")
        expect(center.combo(for: "check.a") == unused && center.isDefault("check.a"), "처음 단축키로")
        center.set(f18, for: "plug.b")
        center.define(.init(id: "check.c", title: "C", group: .app, defaultCombo: f18) {})
        center.flush()
        expect(center.problems["check.c"] == .insideApp("B"), "같은 조합 두 개 → 뒤의 것 끔")
        center.removeAll(pluginID: "plug")
        center.flush()
        expect(center.item("plug.b") == nil && center.problems["check.c"] == nil, "플러그인을 끄면 그 단축키도 내림")
        center.beginRecording()
        expect(!HotKey.registeredCombos.contains(unused), "새 조합을 받는 동안 등록을 내림")
        center.endRecording()
        expect(HotKey.registeredCombos.contains(unused), "다 받으면 다시 등록")
        center.remove(id: "check.a")
        center.remove(id: "check.c")
        center.flush()
        expect(!HotKey.registeredCombos.contains(unused) && !HotKey.registeredCombos.contains(f18), "모두 내림")
        _ = fired

        print(failures == 0 ? "모두 통과" : "실패 \(failures)개")
        return failures == 0 ? 0 : 1
    }
}
#endif
