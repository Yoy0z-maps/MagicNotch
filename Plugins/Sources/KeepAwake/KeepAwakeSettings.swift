import Foundation
import KeepAwakeCore
import Observation

/// 접힌 노치 옆 표시
enum KeepAwakeLiveMode: String, CaseIterable, Identifiable {
    /// 시간을 정해 켰을 때만 (남은 시간)
    case timed
    case always
    case off
    var id: String { rawValue }
}

/// 잠자기 방지 설정 (UserDefaults 키는 "keepawake."으로 시작)
@MainActor
@Observable
final class KeepAwakeSettings {
    /// 노치 버튼·메뉴로 켤 때의 기본 시간 (분, 0은 끌 때까지)
    var defaultMinutes: Int { didSet { save(defaultMinutes, "defaultMinutes") } }
    /// 화면은 꺼져도 됨 (시스템만 깨워 둠)
    var allowDisplaySleep: Bool { didSet { save(allowDisplaySleep, "allowDisplaySleep") } }
    var triggersEnabled: Bool { didSet { save(triggersEnabled, "triggersEnabled") } }
    var triggers: [AppTrigger] {
        didSet {
            if let data = try? JSONEncoder().encode(triggers) { defaults.set(data, forKey: "keepawake.triggers") }
            onChange?()
        }
    }
    /// 앱 조건은 전원에 연결돼 있을 때만
    var triggersNeedPower: Bool { didSet { save(triggersNeedPower, "triggersNeedPower") } }
    /// 배터리로 쓰는 중 이 값(%) 이하면 모두 푼다 (0은 안 씀)
    var batteryFloor: Int { didSet { save(batteryFloor, "batteryFloor") } }
    var liveMode: KeepAwakeLiveMode { didSet { save(liveMode.rawValue, "liveMode") } }

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            "keepawake.defaultMinutes": 0,
            "keepawake.allowDisplaySleep": false,
            "keepawake.triggersEnabled": true,
            "keepawake.triggersNeedPower": false,
            "keepawake.batteryFloor": 10,
            "keepawake.liveMode": KeepAwakeLiveMode.always.rawValue,
        ])
        defaultMinutes = defaults.integer(forKey: "keepawake.defaultMinutes")
        allowDisplaySleep = defaults.bool(forKey: "keepawake.allowDisplaySleep")
        triggersEnabled = defaults.bool(forKey: "keepawake.triggersEnabled")
        triggers = defaults.data(forKey: "keepawake.triggers").flatMap { try? JSONDecoder().decode([AppTrigger].self, from: $0) } ?? []
        triggersNeedPower = defaults.bool(forKey: "keepawake.triggersNeedPower")
        batteryFloor = defaults.integer(forKey: "keepawake.batteryFloor")
        liveMode = KeepAwakeLiveMode(rawValue: defaults.string(forKey: "keepawake.liveMode") ?? "") ?? .always
    }

    private func save(_ value: Any, _ key: String) {
        defaults.set(value, forKey: "keepawake." + key)
        onChange?()
    }
}

/// "끌 때까지", "30분", "1시간 30분"
func keepAwakeDurationTitle(_ minutes: Int) -> String {
    guard minutes > 0 else { return L("끌 때까지") }
    return Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
}
