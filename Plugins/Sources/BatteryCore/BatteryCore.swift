import Foundation

/// 배터리 상태 한 번 읽은 값
public struct BatteryStatus: Equatable, Sendable {
    public var level: Int
    public var isCharging: Bool
    public var isPluggedIn: Bool
    public var isFullyCharged: Bool
    /// 분. nil = 계산 중
    public var minutesToEmpty: Int?
    public var minutesToFull: Int?
    public var cycleCount: Int?
    public var designCycleCount: Int?
    /// mAh
    public var designCapacity: Int?
    public var nominalCapacity: Int?
    /// 와트
    public var adapterWatts: Int?
    public var adapterName: String?
    /// 시스템이 쓰는 전력 (W)
    public var systemLoad: Double?
    /// 배터리로 들어가거나(+) 나오는(−) 전력 (W)
    public var batteryPower: Double?
    public var temperature: Double?
    public var lowPowerMode: Bool

    public init(level: Int, isCharging: Bool = false, isPluggedIn: Bool = false, isFullyCharged: Bool = false,
                minutesToEmpty: Int? = nil, minutesToFull: Int? = nil, cycleCount: Int? = nil, designCycleCount: Int? = nil,
                designCapacity: Int? = nil, nominalCapacity: Int? = nil, adapterWatts: Int? = nil, adapterName: String? = nil,
                systemLoad: Double? = nil, batteryPower: Double? = nil, temperature: Double? = nil, lowPowerMode: Bool = false) {
        self.level = level
        self.isCharging = isCharging
        self.isPluggedIn = isPluggedIn
        self.isFullyCharged = isFullyCharged
        self.minutesToEmpty = minutesToEmpty
        self.minutesToFull = minutesToFull
        self.cycleCount = cycleCount
        self.designCycleCount = designCycleCount
        self.designCapacity = designCapacity
        self.nominalCapacity = nominalCapacity
        self.adapterWatts = adapterWatts
        self.adapterName = adapterName
        self.systemLoad = systemLoad
        self.batteryPower = batteryPower
        self.temperature = temperature
        self.lowPowerMode = lowPowerMode
    }

    /// 설계 용량 대비 지금 최대 용량 (%)
    public var estimatedHealth: Int? {
        guard let designCapacity, let nominalCapacity, designCapacity > 0 else { return nil }
        return min(100, Int((Double(nominalCapacity) / Double(designCapacity) * 100).rounded()))
    }
}

/// 충전 상태를 한 단어로
public enum ChargeState: Equatable, Sendable {
    case charging
    /// 전원은 연결됐지만 충전 한도에 닿아 멈춤
    case heldAtLimit(Int)
    case full
    /// 전원은 연결됐지만 충전하지 않음 (macOS 최적화 충전 등)
    case pluggedNotCharging
    case onBattery

    public static func of(_ status: BatteryStatus, limit: Int?) -> ChargeState {
        if status.isCharging { return .charging }
        guard status.isPluggedIn else { return .onBattery }
        if status.isFullyCharged || status.level >= 100 { return .full }
        if let limit, limit < 100, status.level >= limit - 1 { return .heldAtLimit(limit) }
        return .pluggedNotCharging
    }
}

/// macOS 충전 한도 (`pmset -g battlimit` 출력에서 읽는다. 읽기만 한다)
public enum ChargeLimitParser {
    public static func parse(_ output: String) -> Int? {
        let values = output.split(separator: "\n").compactMap { line -> Int? in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("chargeSocLimitSoc") else { return nil }
            let digits = trimmed.drop(while: { !$0.isNumber }).prefix(while: \.isNumber)
            return Int(digits)
        }
        guard let value = values.min(), (50...100).contains(value) else { return nil }
        return value
    }
}

/// 알림 판단: 같은 알림이 계속 뜨지 않도록, 조건이 풀렸다가 다시 맞을 때만 한 번 알린다
public struct BatteryAlertState: Equatable, Sendable {
    public enum Alert: Equatable, Sendable {
        case reachedTarget(Int)
        case low(Int)
        case hot(Double)
    }

    private var targetArmed = true
    private var lowArmed = true
    private var hotArmed = true
    private var lastLevel: Int?

    public init() {}

    /// - targetLevel: 충전 중 이 %에 닿으면 알림 (nil = 끔)
    /// - lowLevel: 배터리로 쓰는 중 이 % 이하가 되면 알림 (nil = 끔)
    /// - hotTemperature: 이 °C 이상이면 알림 (nil = 끔)
    public mutating func evaluate(_ status: BatteryStatus, targetLevel: Int?, lowLevel: Int?, hotTemperature: Double?) -> [Alert] {
        var alerts: [Alert] = []
        if let targetLevel {
            // 충전 중이거나 방금 목표를 넘었을 때만 (한도에 멈춰 있는 상태로 앱을 켰을 때는 알리지 않는다)
            let crossed = lastLevel.map { $0 < targetLevel } ?? false
            if status.isPluggedIn, status.level >= targetLevel, status.isCharging || crossed {
                if targetArmed { alerts.append(.reachedTarget(status.level)); targetArmed = false }
            } else if !status.isPluggedIn || status.level < targetLevel - 3 {
                targetArmed = true
            }
        }
        lastLevel = status.level
        if let lowLevel {
            if !status.isPluggedIn, status.level <= lowLevel {
                if lowArmed { alerts.append(.low(status.level)); lowArmed = false }
            } else if status.isPluggedIn || status.level > lowLevel + 3 {
                lowArmed = true
            }
        }
        if let hotTemperature, let temperature = status.temperature {
            if temperature >= hotTemperature {
                if hotArmed { alerts.append(.hot(temperature)); hotArmed = false }
            } else if temperature < hotTemperature - 3 {
                hotArmed = true
            }
        }
        return alerts
    }
}

public enum BatteryText {
    /// "2:05" (시간:분)
    public static func duration(minutes: Int) -> String {
        String(format: "%d:%02d", minutes / 60, minutes % 60)
    }
}
