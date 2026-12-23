import Foundation

/// 앱 조건: 이 앱이 실행 중이면(또는 앞에 있을 때만) 잠들지 않는다
public struct AppTrigger: Codable, Hashable, Identifiable, Sendable {
    public var id: String { bundleID }
    public var bundleID: String
    public var name: String
    /// true면 그 앱이 맨 앞에 있을 때만
    public var frontmostOnly: Bool

    public init(bundleID: String, name: String, frontmostOnly: Bool = false) {
        self.bundleID = bundleID
        self.name = name
        self.frontmostOnly = frontmostOnly
    }
}

/// 지금 깨어 있는 이유
public enum KeepAwakeReason: Equatable, Sendable {
    /// 직접 켬. `until`이 nil이면 끌 때까지
    case manual(until: Date?)
    /// 앱 조건
    case app(AppTrigger)
}

/// 지금 상태 (판단에 쓰는 값만)
public struct KeepAwakeState: Sendable {
    public var now: Date
    /// 직접 켠 상태
    public var manualActive: Bool
    public var manualUntil: Date?
    public var triggers: [AppTrigger]
    public var triggersEnabled: Bool
    /// 앱 조건은 전원에 연결돼 있을 때만
    public var triggersNeedPower: Bool
    public var runningBundleIDs: Set<String>
    public var frontmostBundleID: String?
    public var onBattery: Bool
    /// 0...100, 배터리가 없으면 nil
    public var batteryLevel: Int?
    /// 배터리로 쓰는 중 이 값 이하가 되면 모두 푼다 (0이면 안 씀)
    public var batteryFloor: Int

    public init(now: Date = Date(), manualActive: Bool = false, manualUntil: Date? = nil,
                triggers: [AppTrigger] = [], triggersEnabled: Bool = true, triggersNeedPower: Bool = false,
                runningBundleIDs: Set<String> = [], frontmostBundleID: String? = nil,
                onBattery: Bool = false, batteryLevel: Int? = nil, batteryFloor: Int = 0) {
        self.now = now
        self.manualActive = manualActive
        self.manualUntil = manualUntil
        self.triggers = triggers
        self.triggersEnabled = triggersEnabled
        self.triggersNeedPower = triggersNeedPower
        self.runningBundleIDs = runningBundleIDs
        self.frontmostBundleID = frontmostBundleID
        self.onBattery = onBattery
        self.batteryLevel = batteryLevel
        self.batteryFloor = batteryFloor
    }

    /// 배터리가 정한 값 이하로 내려가 모두 풀어야 하는지
    public var batteryTooLow: Bool {
        guard onBattery, batteryFloor > 0, let batteryLevel else { return false }
        return batteryLevel <= batteryFloor
    }

    /// 직접 켠 시간이 끝났는지
    public var manualExpired: Bool {
        guard manualActive, let manualUntil else { return false }
        return manualUntil <= now
    }
}

public enum KeepAwakeRules {
    /// 지금 깨어 있어야 하는 이유. 없으면 nil (잠들어도 됨)
    public static func reason(for state: KeepAwakeState) -> KeepAwakeReason? {
        if state.batteryTooLow { return nil }
        if state.manualActive, !state.manualExpired {
            return .manual(until: state.manualUntil)
        }
        guard state.triggersEnabled, !(state.triggersNeedPower && state.onBattery) else { return nil }
        let match = state.triggers.first { trigger in
            trigger.frontmostOnly ? state.frontmostBundleID == trigger.bundleID
                                  : state.runningBundleIDs.contains(trigger.bundleID)
        }
        return match.map { .app($0) }
    }

    /// 직접 켤 때의 끝나는 시각 (분이 0이면 끌 때까지)
    public static func until(minutes: Int, from now: Date) -> Date? {
        minutes > 0 ? now.addingTimeInterval(TimeInterval(minutes) * 60) : nil
    }

    /// 패널·메뉴에서 고를 수 있는 시간 (분, 0은 끌 때까지)
    public static let presetMinutes = [0, 15, 30, 60, 120, 300]
}
