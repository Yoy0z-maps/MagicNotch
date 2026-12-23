import AppKit
import MagicNotchKit
import Observation
import StopwatchCore

/// 화면 종류
enum StopwatchMode: String, CaseIterable, Identifiable {
    case stopwatch, pomodoro, timer
    var id: String { rawValue }

    var title: String {
        switch self {
        case .stopwatch: L("스톱워치")
        case .pomodoro: L("포모도로")
        case .timer: L("타이머")
        }
    }

    var symbol: String {
        switch self {
        case .stopwatch: "stopwatch"
        case .pomodoro: "brain.head.profile"
        case .timer: "timer"
        }
    }
}

/// 스톱워치·포모도로·타이머 설정 (UserDefaults 키는 "stopwatch."으로 시작)
@MainActor
@Observable
final class StopwatchSettings {
    var focusMinutes: Int { didSet { save(focusMinutes, "focusMinutes") } }
    var shortBreakMinutes: Int { didSet { save(shortBreakMinutes, "shortBreakMinutes") } }
    var longBreakMinutes: Int { didSet { save(longBreakMinutes, "longBreakMinutes") } }
    var rounds: Int { didSet { save(rounds, "rounds") } }
    /// 집중이 끝나면 휴식을 바로 시작
    var autoStartBreaks: Bool { didSet { save(autoStartBreaks, "autoStartBreaks") } }
    /// 휴식이 끝나면 집중을 바로 시작
    var autoStartFocus: Bool { didSet { save(autoStartFocus, "autoStartFocus") } }
    var playSound: Bool { didSet { save(playSound, "playSound") } }
    /// 흐르는 동안 접힌 노치 옆에 시간 표시
    var showLiveActivity: Bool { didSet { save(showLiveActivity, "showLiveActivity") } }
    /// 마지막으로 연 화면
    var mode: StopwatchMode { didSet { defaults.set(mode.rawValue, forKey: "stopwatch.mode") } }
    /// 타이머 시간 (분)
    var timerMinutes: Int { didSet { defaults.set(timerMinutes, forKey: "stopwatch.timerMinutes") } }

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            "stopwatch.focusMinutes": 25, "stopwatch.shortBreakMinutes": 5, "stopwatch.longBreakMinutes": 15,
            "stopwatch.rounds": 4, "stopwatch.autoStartBreaks": true, "stopwatch.autoStartFocus": false,
            "stopwatch.playSound": true, "stopwatch.showLiveActivity": true,
            "stopwatch.mode": StopwatchMode.pomodoro.rawValue, "stopwatch.timerMinutes": 10,
        ])
        focusMinutes = defaults.integer(forKey: "stopwatch.focusMinutes")
        shortBreakMinutes = defaults.integer(forKey: "stopwatch.shortBreakMinutes")
        longBreakMinutes = defaults.integer(forKey: "stopwatch.longBreakMinutes")
        rounds = defaults.integer(forKey: "stopwatch.rounds")
        autoStartBreaks = defaults.bool(forKey: "stopwatch.autoStartBreaks")
        autoStartFocus = defaults.bool(forKey: "stopwatch.autoStartFocus")
        playSound = defaults.bool(forKey: "stopwatch.playSound")
        showLiveActivity = defaults.bool(forKey: "stopwatch.showLiveActivity")
        mode = StopwatchMode(rawValue: defaults.string(forKey: "stopwatch.mode") ?? "") ?? .pomodoro
        timerMinutes = max(1, defaults.integer(forKey: "stopwatch.timerMinutes"))
    }

    var pomodoroConfig: PomodoroConfig {
        PomodoroConfig(focusMinutes: focusMinutes, shortBreakMinutes: shortBreakMinutes,
                       longBreakMinutes: longBreakMinutes, roundsBeforeLongBreak: rounds)
    }

    private func save(_ value: Any, _ key: String) {
        defaults.set(value, forKey: "stopwatch." + key)
        onChange?()
    }
}

/// 스톱워치·포모도로·타이머 상태. 노치를 접어도 계속 흐른다.
@MainActor
@Observable
final class StopwatchModel {
    let settings: StopwatchSettings
    private(set) var stopwatch = Stopwatch()
    private(set) var pomodoro: Pomodoro
    private(set) var timer: Countdown

    /// 상태가 바뀔 때 (노치 옆 표시·메뉴)
    @ObservationIgnored var onChange: (() -> Void)?
    /// 포모도로 단계나 타이머가 끝났을 때 (알림 글)
    @ObservationIgnored var onFinish: ((String, String) -> Void)?
    @ObservationIgnored private var finishTimer: Timer?

    init(settings: StopwatchSettings) {
        self.settings = settings
        pomodoro = Pomodoro(config: settings.pomodoroConfig)
        timer = Countdown(duration: TimeInterval(settings.timerMinutes * 60))
    }

    var isAnythingRunning: Bool { stopwatch.isRunning || pomodoro.countdown.isRunning || timer.isRunning }

    // MARK: 스톱워치

    func toggleStopwatch() {
        let now = Date()
        if stopwatch.isRunning { stopwatch.pause(at: now) } else { stopwatch.start(at: now); started() }
        changed()
    }

    func lapOrReset() {
        if stopwatch.isRunning { stopwatch.lap(at: Date()) } else { stopwatch.reset() }
        changed()
    }

    // MARK: 포모도로

    func togglePomodoro() {
        let now = Date()
        if pomodoro.countdown.isRunning { pomodoro.pause(at: now) } else { pomodoro.start(at: now); started() }
        changed()
    }

    func skipPhase() {
        pomodoro.advance(at: Date(), autoStart: pomodoro.countdown.isRunning)
        changed()
    }

    func resetPomodoro() {
        pomodoro.config = settings.pomodoroConfig
        pomodoro.reset()
        changed()
    }

    /// 설정에서 시간을 바꾸면, 흐르지 않을 때만 새 설정으로 되돌린다
    func settingsChanged() {
        let untouched = !pomodoro.countdown.isRunning
            && pomodoro.countdown.remaining(at: Date()) == pomodoro.countdown.duration
        pomodoro.config = settings.pomodoroConfig
        if untouched, pomodoro.phase == .focus, pomodoro.completedFocus == 0 { pomodoro.reset() }
        if !timer.isRunning, timer.remaining(at: Date()) == timer.duration {
            timer = Countdown(duration: TimeInterval(settings.timerMinutes * 60))
        }
        changed()
    }

    // MARK: 타이머

    func toggleTimer() {
        let now = Date()
        if timer.isRunning { timer.pause(at: now) } else {
            if timer.isFinished(at: now) { timer = Countdown(duration: TimeInterval(settings.timerMinutes * 60)) }
            timer.start(at: now)
            started()
        }
        changed()
    }

    func setTimer(minutes: Int) {
        settings.timerMinutes = max(1, min(600, minutes))
        timer = Countdown(duration: TimeInterval(settings.timerMinutes * 60))
        changed()
    }

    func resetTimer() {
        timer = Countdown(duration: TimeInterval(settings.timerMinutes * 60))
        changed()
    }

    // MARK: 끝났는지 확인

    func stopAll() {
        let now = Date()
        stopwatch.pause(at: now)
        pomodoro.pause(at: now)
        timer.pause(at: now)
        finishTimer?.invalidate()
        finishTimer = nil
    }

    private func started() { PluginEvent.post("stopwatch.started") }

    private func changed() {
        scheduleFinishCheck()
        onChange?()
    }

    /// 가장 먼저 끝나는 카운트다운에 맞춰 확인을 예약한다
    private func scheduleFinishCheck() {
        finishTimer?.invalidate()
        finishTimer = nil
        let ends = [pomodoro.countdown.endsAt, timer.endsAt].compactMap { $0 }
        guard let first = ends.min() else { return }
        let check = Timer(fire: first.addingTimeInterval(0.05), interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkFinished() }
        }
        RunLoop.main.add(check, forMode: .common)
        finishTimer = check
    }

    func checkFinished() {
        let now = Date()
        if pomodoro.countdown.isRunning, pomodoro.countdown.isFinished(at: now) {
            let ended = pomodoro.phase
            let autoStart = ended == .focus ? settings.autoStartBreaks : settings.autoStartFocus
            pomodoro.advance(at: now, autoStart: autoStart)
            let minutes = pomodoro.config.minutes(for: pomodoro.phase)
            switch pomodoro.phase {
            case .shortBreak: onFinish?("cup.and.saucer.fill", L("집중 끝 · \(minutes)분 쉬어요"))
            case .longBreak: onFinish?("cup.and.saucer.fill", L("잘했어요 · \(minutes)분 길게 쉬어요"))
            case .focus: onFinish?("brain.head.profile", L("휴식 끝 · 다시 집중"))
            }
        }
        if timer.isRunning, timer.isFinished(at: now) {
            timer = Countdown(duration: TimeInterval(settings.timerMinutes * 60))
            onFinish?("timer", L("타이머 끝"))
        }
        changed()
    }

    #if DEBUG
    /// 스토어 그림용
    func debugSample() {
        let now = Date()
        pomodoro.start(at: now.addingTimeInterval(-(25 * 60 - 14 * 60 - 32)))
        stopwatch.start(at: now.addingTimeInterval(-83.4))
        stopwatch.lap(at: now.addingTimeInterval(-41))
        stopwatch.lap(at: now.addingTimeInterval(-12))
    }
    #endif
}
