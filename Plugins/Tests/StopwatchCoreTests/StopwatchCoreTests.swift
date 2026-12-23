import Foundation
import Testing
@testable import StopwatchCore

@Suite struct StopwatchCoreTests {
    let t0 = Date(timeIntervalSince1970: 1_000)

    @Test func stopwatchStartPauseLap() {
        var watch = Stopwatch()
        watch.start(at: t0)
        #expect(watch.elapsed(at: t0.addingTimeInterval(5)) == 5)
        watch.lap(at: t0.addingTimeInterval(5))
        watch.pause(at: t0.addingTimeInterval(8))
        #expect(!watch.isRunning)
        #expect(watch.elapsed(at: t0.addingTimeInterval(100)) == 8)
        watch.start(at: t0.addingTimeInterval(100))
        watch.lap(at: t0.addingTimeInterval(102))
        #expect(watch.laps == [5, 10])
        #expect(watch.lapSplits == [5, 5])
        watch.reset()
        #expect(watch.elapsed(at: t0) == 0 && watch.laps.isEmpty)
    }

    @Test func countdownPauseKeepsRemaining() {
        var down = Countdown(duration: 60)
        down.start(at: t0)
        #expect(down.remaining(at: t0.addingTimeInterval(20)) == 40)
        down.pause(at: t0.addingTimeInterval(20))
        #expect(down.remaining(at: t0.addingTimeInterval(500)) == 40)
        down.start(at: t0.addingTimeInterval(500))
        #expect(down.isFinished(at: t0.addingTimeInterval(540)))
        #expect(down.interval(at: t0.addingTimeInterval(510)) == t0.addingTimeInterval(480)...t0.addingTimeInterval(540))
    }

    @Test func pomodoroCycle() {
        var pomo = Pomodoro(config: PomodoroConfig(focusMinutes: 25, shortBreakMinutes: 5, longBreakMinutes: 15, roundsBeforeLongBreak: 2))
        #expect(pomo.phase == .focus && pomo.focusNumber == 1)
        pomo.advance(at: t0, autoStart: false)
        #expect(pomo.phase == .shortBreak && pomo.countdown.duration == 300 && !pomo.countdown.isRunning)
        pomo.advance(at: t0, autoStart: true)
        #expect(pomo.phase == .focus && pomo.focusNumber == 2 && pomo.countdown.isRunning)
        pomo.advance(at: t0, autoStart: false)
        #expect(pomo.phase == .longBreak && pomo.countdown.duration == 900)
        pomo.advance(at: t0, autoStart: false)
        #expect(pomo.phase == .focus && pomo.completedFocus == 0)
    }

    @Test func clockText() {
        #expect(TimeText.clock(0) == "0:00")
        #expect(TimeText.clock(723) == "12:03")
        #expect(TimeText.clock(3723) == "1:02:03")
        #expect(TimeText.clock(723.456, hundredths: true) == "12:03.45")
    }
}
