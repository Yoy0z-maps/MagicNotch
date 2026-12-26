import Foundation

/// CPU 시간 카운터 (사용자·시스템·쉼·nice 틱)
public struct CPUTicks: Equatable, Sendable {
    public var user: UInt64
    public var system: UInt64
    public var idle: UInt64
    public var nice: UInt64

    public init(user: UInt64, system: UInt64, idle: UInt64, nice: UInt64) {
        self.user = user
        self.system = system
        self.idle = idle
        self.nice = nice
    }

    /// 두 시점 사이 사용률 0...1 (카운터가 줄었으면 0)
    public static func usage(from old: CPUTicks, to new: CPUTicks) -> Double {
        func delta(_ a: UInt64, _ b: UInt64) -> Double { b >= a ? Double(b - a) : 0 }
        let busy = delta(old.user, new.user) + delta(old.system, new.system) + delta(old.nice, new.nice)
        let total = busy + delta(old.idle, new.idle)
        return total > 0 ? min(1, busy / total) : 0
    }
}

public enum MonitorMath {
    /// 32비트 카운터의 증가량. 줄었으면 한 바퀴 돈 것으로 보되, 너무 크게 나오면
    /// (장치를 뺐다 꽂아 0부터 다시 센 경우) 0으로 한다.
    public static func counterDelta(old: UInt32, new: UInt32) -> UInt64 {
        let delta = new &- old
        return new >= old || delta < 1 << 31 ? UInt64(delta) : 0
    }

    /// 네트워크 장치마다 따로 센 카운터의 증가량 합. 그사이 생기거나 사라진 장치는 건너뛴다.
    /// (합계끼리 비교하면 장치를 뺄 때 값이 크게 줄어 계산이 깨진다)
    public static func counterDelta(old: [String: UInt32], new: [String: UInt32]) -> UInt64 {
        new.reduce(0) { sum, item in
            old[item.key].map { sum + counterDelta(old: $0, new: item.value) } ?? sum
        }
    }

    /// 초당 바이트
    public static func rate(bytes: UInt64, seconds: TimeInterval) -> Double {
        seconds > 0 ? Double(bytes) / seconds : 0
    }

    /// 프로세스 CPU 사용률 (100% = 코어 하나 전부)
    public static func processCPU(oldNanos: UInt64, newNanos: UInt64, seconds: TimeInterval) -> Double {
        guard seconds > 0, newNanos >= oldNanos else { return 0 }
        return Double(newNanos - oldNanos) / (seconds * 1_000_000_000)
    }

    /// "1.2 MB/s", "820 KB/s" ("Zero KB" 대신 "0 KB")
    public static func rateText(_ bytesPerSecond: Double) -> String {
        format(Int64(bytesPerSecond.rounded()), style: .file) + "/s"
    }

    /// "11.2 GB"
    public static func bytesText(_ bytes: UInt64) -> String {
        format(Int64(clamping: bytes), style: .memory)
    }

    private static func format(_ bytes: Int64, style: ByteCountFormatter.CountStyle) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = style
        formatter.allowsNonnumericFormatting = false
        return formatter.string(fromByteCount: bytes)
    }
}

/// 최근 값 N개 (그래프용)
public struct History: Equatable, Sendable {
    public private(set) var values: [Double] = []
    public let capacity: Int

    public init(capacity: Int = 60) {
        self.capacity = capacity
    }

    public mutating func append(_ value: Double) {
        values.append(value)
        if values.count > capacity { values.removeFirst(values.count - capacity) }
    }

    public var last: Double? { values.last }
    public var maxValue: Double { values.max() ?? 0 }
}
