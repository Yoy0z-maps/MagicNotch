import Foundation
import Testing
@testable import SystemMonitorCore

@Suite struct MonitorMathTests {
    @Test func cpuUsage() {
        let old = CPUTicks(user: 100, system: 50, idle: 850, nice: 0)
        let new = CPUTicks(user: 130, system: 70, idle: 900, nice: 0)
        // 바쁨 50, 전체 100
        #expect(CPUTicks.usage(from: old, to: new) == 0.5)
        #expect(CPUTicks.usage(from: new, to: new) == 0)
        // 카운터가 줄면 (재시작 등) 0으로
        #expect(CPUTicks.usage(from: new, to: old) == 0)
    }

    @Test func counterWrap() {
        #expect(MonitorMath.counterDelta(old: 100, new: 300) == 200)
        #expect(MonitorMath.counterDelta(old: (1 << 32) - 100, new: 50) == 150)
    }

    @Test func rates() {
        #expect(MonitorMath.rate(bytes: 2_000, seconds: 2) == 1_000)
        #expect(MonitorMath.rate(bytes: 2_000, seconds: 0) == 0)
        #expect(MonitorMath.processCPU(oldNanos: 0, newNanos: 500_000_000, seconds: 1) == 0.5)
        #expect(MonitorMath.processCPU(oldNanos: 0, newNanos: 2_000_000_000, seconds: 1) == 2)
    }

    @Test func historyKeepsLatest() {
        var history = History(capacity: 3)
        for value in [1.0, 2, 3, 4] { history.append(value) }
        #expect(history.values == [2, 3, 4])
        #expect(history.maxValue == 4 && history.last == 4)
    }
}

@Suite struct MonitorTextTests {
    @Test func zeroIsNumeric() {
        #expect(MonitorMath.bytesText(0).contains("0"))
        #expect(MonitorMath.rateText(0).hasSuffix("/s"))
        #expect(MonitorMath.rateText(0).contains("0"))
    }
}
