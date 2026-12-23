import Foundation
import Observation

/// 접힌 노치 옆 표시
enum BatteryLiveMode: String, CaseIterable, Identifiable {
    case off, charging, always
    var id: String { rawValue }
}

/// 배터리 설정 (UserDefaults 키는 "battery."으로 시작)
@MainActor
@Observable
final class BatterySettings {
    /// 충전 중 이 %에 닿으면 알림 (0 = 끔)
    var targetLevel: Int { didSet { save(targetLevel, "targetLevel") } }
    /// 배터리 사용 중 이 % 이하가 되면 알림 (0 = 끔)
    var lowLevel: Int { didSet { save(lowLevel, "lowLevel") } }
    /// 이 °C 이상이면 알림 (0 = 끔)
    var hotTemperature: Int { didSet { save(hotTemperature, "hotTemperature") } }
    var playSound: Bool { didSet { save(playSound, "playSound") } }
    var liveMode: BatteryLiveMode { didSet { save(liveMode.rawValue, "liveMode") } }
    var useFahrenheit: Bool { didSet { save(useFahrenheit, "useFahrenheit") } }

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            "battery.targetLevel": 80, "battery.lowLevel": 20, "battery.hotTemperature": 40, "battery.playSound": true,
            "battery.liveMode": BatteryLiveMode.charging.rawValue,
            "battery.useFahrenheit": Locale.current.measurementSystem == .us,
        ])
        targetLevel = defaults.integer(forKey: "battery.targetLevel")
        lowLevel = defaults.integer(forKey: "battery.lowLevel")
        hotTemperature = defaults.integer(forKey: "battery.hotTemperature")
        playSound = defaults.bool(forKey: "battery.playSound")
        liveMode = BatteryLiveMode(rawValue: defaults.string(forKey: "battery.liveMode") ?? "") ?? .charging
        useFahrenheit = defaults.bool(forKey: "battery.useFahrenheit")
    }

    func temperatureText(_ celsius: Double) -> String {
        useFahrenheit ? String(format: "%.0f°F", celsius * 9 / 5 + 32) : String(format: "%.1f°C", celsius)
    }

    private func save(_ value: Any, _ key: String) {
        defaults.set(value, forKey: "battery." + key)
        onChange?()
    }
}
