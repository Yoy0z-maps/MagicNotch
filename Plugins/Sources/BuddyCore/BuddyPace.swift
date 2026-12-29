import Foundation

/// 이펙트 단계. CPU 사용률이 오를수록 이펙트가 많아진다.
public enum BuddyTier: Int, CaseIterable, Comparable, Sendable {
    case calm, brisk, busy, blazing

    public static func < (a: BuddyTier, b: BuddyTier) -> Bool { a.rawValue < b.rawValue }

    /// 이 단계가 시작하는 사용률
    public var threshold: Double {
        switch self {
        case .calm: 0
        case .brisk: 0.2
        case .busy: 0.45
        case .blazing: 0.75
        }
    }

    /// 사용률에 맞는 단계. 경계에서 오락가락하지 않도록, 내려갈 때는 경계보다 5%p 더 낮아져야 한다.
    public static func tier(for usage: Double, current: BuddyTier) -> BuddyTier {
        let target = allCases.last { usage >= $0.threshold } ?? .calm
        guard target < current else { return target }
        return allCases.last { $0 <= current && usage >= $0.threshold - ($0 == .calm ? 0 : 0.05) } ?? .calm
    }
}

/// 움직이는 속도 계산
public enum BuddyPace {
    /// 한 바퀴(걸음 한 번)를 나눈 그림 수
    public static let frameCount = 10

    /// 다음 그림까지의 시간(초). 쉬는 동안 0.2초(초당 5장), 가장 바쁠 때 0.04초(초당 25장)
    public static func frameInterval(usage: Double) -> TimeInterval {
        let usage = usage.isFinite ? min(1, max(0, usage)) : 0
        return 1 / (5 + 20 * usage)
    }

    /// 갑자기 빨라지거나 느려지지 않게 새 값으로 조금씩 옮겨 간다. 첫 값은 그대로 쓴다.
    public static func smoothed(previous: Double?, sample: Double) -> Double {
        guard let previous else { return sample }
        return previous + (sample - previous) * 0.6
    }
}
