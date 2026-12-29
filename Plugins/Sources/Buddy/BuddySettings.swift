import Foundation
import Observation

/// 마법봉이 아닌 캐릭터를 어디에 보일지
enum BuddyPlacement: String, CaseIterable, Identifiable {
    /// 마법봉 자리에 대신
    case replace
    /// 마법봉은 그대로 두고 따로 하나 더
    case beside

    var id: String { rawValue }
}

@MainActor
@Observable
final class BuddySettings {
    var character: BuddyCharacter { didSet { save(character.rawValue, "character") } }
    var placement: BuddyPlacement { didSet { save(placement.rawValue, "placement") } }
    var colorful: Bool { didSet { save(colorful, "colorful") } }
    var showPercent: Bool { didSet { save(showPercent, "showPercent") } }

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        character = defaults.string(forKey: "buddy.character").flatMap(BuddyCharacter.init) ?? .wand
        placement = defaults.string(forKey: "buddy.placement").flatMap(BuddyPlacement.init) ?? .replace
        colorful = defaults.object(forKey: "buddy.colorful") as? Bool ?? true
        showPercent = defaults.bool(forKey: "buddy.showPercent")
    }

    private func save(_ value: Any, _ key: String) {
        defaults.set(value, forKey: "buddy.\(key)")
        onChange?()
    }
}
