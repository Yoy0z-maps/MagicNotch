import Foundation

/// 스톱워치: 시작·일시정지·랩. 시각을 받아 계산만 한다 (테스트하기 쉽게).
public struct Stopwatch: Equatable, Sendable {
    /// 지금 흐르는 구간의 시작 (멈춰 있으면 nil)
    public private(set) var runningSince: Date?
    /// 멈추기 전까지 쌓인 시간
    public private(set) var accumulated: TimeInterval = 0
    /// 랩마다 그 시점까지의 전체 시간
    public private(set) var laps: [TimeInterval] = []

    public init() {}

    public var isRunning: Bool { runningSince != nil }

    public func elapsed(at now: Date) -> TimeInterval {
        accumulated + (runningSince.map { max(0, now.timeIntervalSince($0)) } ?? 0)
    }

    public mutating func start(at now: Date) {
        guard runningSince == nil else { return }
        runningSince = now
    }

    public mutating func pause(at now: Date) {
        guard let runningSince else { return }
        accumulated += max(0, now.timeIntervalSince(runningSince))
        self.runningSince = nil
    }

    public mutating func lap(at now: Date) {
        guard isRunning else { return }
        laps.append(elapsed(at: now))
    }

    public mutating func reset() {
        self = Stopwatch()
    }

    /// 랩 구간 길이 (첫 랩은 0부터)
    public var lapSplits: [TimeInterval] {
        zip(laps, [0] + laps).map { $0 - $1 }
    }
}

/// 포모도로 단계
public enum PomodoroPhase: String, Codable, Sendable {
    case focus, shortBreak, longBreak
}

/// 포모도로 설정 (분)
public struct PomodoroConfig: Equatable, Codable, Sendable {
    public var focusMinutes: Int
    public var shortBreakMinutes: Int
    public var longBreakMinutes: Int
    /// 긴 휴식 전까지 집중 횟수
    public var roundsBeforeLongBreak: Int

    public init(focusMinutes: Int = 25, shortBreakMinutes: Int = 5, longBreakMinutes: Int = 15, roundsBeforeLongBreak: Int = 4) {
        self.focusMinutes = focusMinutes
        self.shortBreakMinutes = shortBreakMinutes
        self.longBreakMinutes = longBreakMinutes
        self.roundsBeforeLongBreak = roundsBeforeLongBreak
    }

    public func minutes(for phase: PomodoroPhase) -> Int {
        switch phase {
        case .focus: max(1, focusMinutes)
        case .shortBreak: max(1, shortBreakMinutes)
        case .longBreak: max(1, longBreakMinutes)
        }
    }
}

/// 카운트다운 (포모도로 한 단계, 타이머). 일시정지하면 남은 시간을 기억한다.
public struct Countdown: Equatable, Sendable {
    public private(set) var duration: TimeInterval
    /// 흐르는 중이면 끝나는 시각
    public private(set) var endsAt: Date?
    /// 멈춰 있을 때 남은 시간
    public private(set) var pausedRemaining: TimeInterval

    public init(duration: TimeInterval) {
        self.duration = max(0, duration)
        pausedRemaining = self.duration
    }

    public var isRunning: Bool { endsAt != nil }

    public func remaining(at now: Date) -> TimeInterval {
        if let endsAt { return max(0, endsAt.timeIntervalSince(now)) }
        return pausedRemaining
    }

    public func isFinished(at now: Date) -> Bool { remaining(at: now) <= 0 }

    /// 0...1 (남은 비율)
    public func fractionRemaining(at now: Date) -> Double {
        duration > 0 ? remaining(at: now) / duration : 0
    }

    public mutating func start(at now: Date) {
        guard endsAt == nil, pausedRemaining > 0 else { return }
        endsAt = now.addingTimeInterval(pausedRemaining)
    }

    public mutating func pause(at now: Date) {
        guard let endsAt else { return }
        pausedRemaining = max(0, endsAt.timeIntervalSince(now))
        self.endsAt = nil
    }

    /// 흐르는 중일 때 지금 구간 (시작 시각...끝나는 시각, 노치 옆 표시용)
    public func interval(at now: Date) -> ClosedRange<Date>? {
        guard let endsAt else { return nil }
        let start = endsAt.addingTimeInterval(-duration)
        return min(start, endsAt)...endsAt
    }
}

/// 포모도로: 집중 → 짧은 휴식 → … → 긴 휴식
public struct Pomodoro: Equatable, Sendable {
    public var config: PomodoroConfig
    public private(set) var phase: PomodoroPhase = .focus
    /// 끝낸 집중 횟수 (긴 휴식 뒤 0으로)
    public private(set) var completedFocus = 0
    public private(set) var countdown: Countdown

    public init(config: PomodoroConfig = PomodoroConfig()) {
        self.config = config
        countdown = Countdown(duration: TimeInterval(config.minutes(for: .focus) * 60))
    }

    /// 지금이 몇 번째 집중인지 (1부터)
    public var focusNumber: Int { min(completedFocus + (phase == .focus ? 1 : 0), config.roundsBeforeLongBreak) }

    public mutating func start(at now: Date) { countdown.start(at: now) }
    public mutating func pause(at now: Date) { countdown.pause(at: now) }

    /// 지금 단계를 끝내고 다음 단계로 (시간이 다 됐을 때나 건너뛸 때). `autoStart`면 바로 흐른다.
    public mutating func advance(at now: Date, autoStart: Bool) {
        switch phase {
        case .focus:
            completedFocus += 1
            phase = completedFocus >= max(1, config.roundsBeforeLongBreak) ? .longBreak : .shortBreak
        case .shortBreak:
            phase = .focus
        case .longBreak:
            completedFocus = 0
            phase = .focus
        }
        countdown = Countdown(duration: TimeInterval(config.minutes(for: phase) * 60))
        if autoStart { countdown.start(at: now) }
    }

    /// 처음 집중으로 되돌린다 (설정이 바뀌었을 때도)
    public mutating func reset() {
        phase = .focus
        completedFocus = 0
        countdown = Countdown(duration: TimeInterval(config.minutes(for: .focus) * 60))
    }
}

public enum TimeText {
    /// 12:03, 1:02:03 (스톱워치는 소수 둘째 자리까지: 12:03.45)
    public static func clock(_ seconds: TimeInterval, hundredths: Bool = false) -> String {
        let total = max(0, seconds)
        let whole = Int(total)
        let h = whole / 3600, m = (whole % 3600) / 60, s = whole % 60
        var text = h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
        if hundredths { text += String(format: ".%02d", Int((total - Double(whole)) * 100) % 100) }
        return text
    }
}
