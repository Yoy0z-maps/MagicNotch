import AppKit
import MagicNotchCore
import MagicNotchKit

/// 앱과 플러그인의 단축키를 한곳에서 관리한다 (설정 → 단축키).
///
/// - 사용자가 바꾼 조합은 `shortcuts`(ID → [키 코드, 수정키], 끈 것은 빈 배열)에 저장한다.
/// - 등록할 때 독점(`kEventHotKeyExclusive`)으로 먼저 해 보고, 다른 앱이 독점으로 쓰고 있으면 알린다.
/// - macOS 단축키와 겹치면 이름을 알려 주고 시스템 설정을 바로 열 수 있게 한다.
@MainActor
@Observable
final class ShortcutCenter {
    enum Group: Hashable {
        case app
        case plugin(String)
    }

    struct Item: Identifiable {
        let id: String
        let title: String
        let group: Group
        let defaultCombo: KeyCombo?
        let action: @MainActor () -> Void
    }

    enum Problem: Equatable {
        /// macOS 단축키와 겹친다 (macOS가 먼저 받는다)
        case system(SystemShortcut)
        /// 다른 앱이 독점으로 쓰고 있다
        case anotherApp
        /// Magic Notch 안의 다른 기능과 겹친다
        case insideApp(String)
        /// 등록하지 못했다
        case notRegistered
        /// 모든 앱의 ⌘ 단축키 대신 실행된다
        case commonAppShortcut

        /// 실제로 동작하지 않거나 다른 단축키를 막는 문제인지 (노치 알림을 띄울 만한지)
        var isConflict: Bool {
            switch self {
            case .system, .anotherApp, .insideApp, .notRegistered: true
            case .commonAppShortcut: false
            }
        }
    }

    private(set) var items: [Item] = []
    private(set) var problems: [String: Problem] = [:]
    /// 단축키를 새로 받는 중 (그동안은 등록을 내려서, 지금 단축키를 눌러도 기능이 실행되지 않고 기록된다)
    private(set) var isRecording = false

    @ObservationIgnored private var hotKeys: [String: HotKey] = [:]
    @ObservationIgnored private let defaults: UserDefaults
    /// false면 실제로 등록하지 않는다 (스냅샷·미리보기: 사용자의 다른 앱 단축키를 가로채지 않게)
    @ObservationIgnored private let registersHotKeys: Bool
    @ObservationIgnored private static let storageKey = "shortcuts"
    /// 조합이 바뀌었을 때 (메뉴의 단축키 표시 등)
    @ObservationIgnored var onChange: (() -> Void)?

    /// 사용자가 바꾼 조합 (화면이 바로 따라 바뀌도록 관찰한다)
    private var saved: [String: [Int]]

    init(defaults: UserDefaults = .standard, registersHotKeys: Bool = true) {
        self.defaults = defaults
        self.registersHotKeys = registersHotKeys
        saved = defaults.dictionary(forKey: Self.storageKey) as? [String: [Int]] ?? [:]
    }

    // MARK: 항목

    func define(_ item: Item) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index] = item   // 순서를 지킨다
        } else {
            items.append(item)
        }
        scheduleRegister()
    }

    func remove(id: String) {
        guard items.contains(where: { $0.id == id }) else { return }
        items.removeAll { $0.id == id }
        scheduleRegister()
    }

    /// 플러그인을 끄거나 지웠을 때
    func removeAll(pluginID: String) {
        let before = items.count
        items.removeAll { $0.id == pluginID || $0.id.hasPrefix(pluginID + ".") }
        if items.count != before { scheduleRegister() }
    }

    /// 플러그인이 단축키 여러 개를 잇달아 맡길 때 한 번만 다시 등록한다
    @ObservationIgnored private var registerScheduled = false

    private func scheduleRegister() {
        guard !registerScheduled else { return }
        registerScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self, self.registerScheduled else { return }
            self.registerAll()
        }
    }

    /// 미뤄 둔 등록을 지금 한다 (점검용)
    func flush() {
        if registerScheduled { registerAll() }
    }

    func item(_ id: String) -> Item? { items.first { $0.id == id } }

    // MARK: 조합

    private var custom: [String: [Int]] {
        get { saved }
        set {
            saved = newValue
            defaults.set(newValue, forKey: Self.storageKey)
        }
    }

    /// 지금 쓰는 조합 (꺼져 있으면 nil)
    func combo(for id: String) -> KeyCombo? {
        if let saved = custom[id] {
            return saved.count == 2 ? KeyCombo(keyCode: saved[0], modifiers: saved[1]) : nil
        }
        return item(id)?.defaultCombo
    }

    func isDefault(_ id: String) -> Bool { custom[id] == nil }

    /// 조합을 바꾼다. nil이면 끈다.
    func set(_ combo: KeyCombo?, for id: String) {
        var saved = custom
        if combo == item(id)?.defaultCombo {
            saved.removeValue(forKey: id)
        } else {
            saved[id] = combo.map { [$0.keyCode, $0.modifiers] } ?? []
        }
        custom = saved
        changed()
    }

    func reset(_ id: String) {
        var saved = custom
        saved.removeValue(forKey: id)
        custom = saved
        changed()
    }

    private func changed() {
        registerAll()
        onChange?()
        NotificationCenter.default.post(name: ShortcutEvents.didChange, object: nil)
    }

    /// 새 조합을 받기 전에 확인한다. 고를 수 없으면 그 까닭.
    func validate(_ combo: KeyCombo, for id: String) -> String? {
        switch ShortcutRules.check(keyCode: combo.keyCode, modifiers: combo.modifiers,
                                   isFunctionKey: KeyCombo.isFunctionKey(combo.keyCode)) {
        case .needsModifier:
            return String(localized: "⌘, ⌥, ⌃ 중 하나와 함께 눌러 주세요.")
        case .reserved:
            return String(localized: "macOS가 쓰는 단축키(\(combo.displayString))라 고를 수 없습니다.")
        case .ok, .commonAppShortcut:
            break
        }
        if let other = items.first(where: { $0.id != id && self.combo(for: $0.id) == combo }) {
            return String(localized: "이미 '\(other.title)'에 쓰고 있습니다.")
        }
        if unmanagedCombos().contains(combo) {
            return String(localized: "다른 플러그인(캡처·창 정렬 등)이 이미 쓰고 있습니다.")
        }
        return nil
    }

    // MARK: 새 조합 받기

    func beginRecording() {
        guard !isRecording else { return }
        isRecording = true
        hotKeys = [:]
    }

    func endRecording() {
        guard isRecording else { return }
        isRecording = false
        registerAll()
    }

    // MARK: 등록

    /// 이 센터가 아닌 곳(캡처·창 정렬 플러그인이 직접 등록한 것)에서 쓰는 조합
    private func unmanagedCombos() -> Set<KeyCombo> {
        var all = HotKey.registeredCombos
        for id in hotKeys.keys {
            if let combo = combo(for: id), let index = all.firstIndex(of: combo) { all.remove(at: index) }
        }
        return Set(all)
    }

    private func registerAll() {
        registerScheduled = false
        hotKeys = [:]
        guard !isRecording, registersHotKeys else {
            refreshProblems()
            return
        }
        var used = Set<KeyCombo>()
        for item in items {
            guard let combo = combo(for: item.id), !used.contains(combo) else { continue }
            let action = item.action
            if let hotKey = HotKey(combo: combo, exclusive: true, handler: { MainActor.assumeIsolated { action() } }) {
                hotKeys[item.id] = hotKey
                used.insert(combo)
            }
        }
        refreshProblems()
    }

    /// macOS 단축키는 사용자가 시스템 설정에서 바꿀 수 있으므로, 설정 화면을 보는 동안 되풀이해 부른다
    func refreshProblems() {
        var found: [String: Problem] = [:]
        var owners: [KeyCombo: String] = [:]
        let active = SystemShortcuts.activeCombos()
        for item in items {
            guard let combo = combo(for: item.id) else { continue }
            if let owner = owners[combo] {
                found[item.id] = .insideApp(owner)
                continue
            }
            owners[combo] = item.title
            if let system = SystemShortcuts.conflict(for: combo, active: active) {
                found[item.id] = .system(system)
            } else if isRecording {
                continue
            } else if registersHotKeys, hotKeys[item.id] == nil {
                found[item.id] = .notRegistered
            } else if hotKeys[item.id]?.takenByAnotherApp == true {
                found[item.id] = .anotherApp
            } else if ShortcutRules.check(keyCode: combo.keyCode, modifiers: combo.modifiers,
                                          isFunctionKey: KeyCombo.isFunctionKey(combo.keyCode)) == .commonAppShortcut {
                found[item.id] = .commonAppShortcut
            }
        }
        if found != problems { problems = found }
    }

    /// 겹치는 단축키를 한 줄로 (노치 알림을 한 번만 띄우려고 비교한다)
    var conflictSignature: String {
        items.compactMap { item -> String? in
            guard let problem = problems[item.id], problem.isConflict, let combo = combo(for: item.id) else { return nil }
            return "\(item.id)=\(combo.keyCode),\(combo.modifiers)"
        }.sorted().joined(separator: ";")
    }

    /// 겹치는 단축키 중 첫 번째
    var firstConflict: (item: Item, combo: KeyCombo)? {
        for item in items {
            if let problem = problems[item.id], problem.isConflict, let combo = combo(for: item.id) { return (item, combo) }
        }
        return nil
    }
}
