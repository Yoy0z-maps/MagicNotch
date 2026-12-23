import Foundation

/// 따로 쓰던 MacMagic 앱(com.macmagic.macos)의 소리 설정을 한 번 가져온다. (매직 플러그인과 같은 키)
enum LegacyMacMagic {
    static let suiteName = "com.macmagic.macos"

    static var defaults: UserDefaults? { UserDefaults(suiteName: suiteName) }

    static func migrateSoundSettings() {
        guard let legacy = defaults, !UserDefaults.standard.bool(forKey: "macmagic.soundMigrated") else { return }
        for event in SoundEvent.allCases {
            for key in [event.userDefaultsKey, event.enabledKey] where UserDefaults.standard.object(forKey: key) == nil {
                if let value = legacy.object(forKey: key) {
                    UserDefaults.standard.set(value, forKey: key)
                }
            }
        }
        UserDefaults.standard.set(true, forKey: "macmagic.soundMigrated")
    }
}
