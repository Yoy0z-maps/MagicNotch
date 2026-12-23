import Foundation
import Testing
@testable import KeepAwakeCore

@Suite struct KeepAwakeRulesTests {
    let now = Date(timeIntervalSince1970: 1_000_000)
    let zoom = AppTrigger(bundleID: "us.zoom.xos", name: "zoom.us")
    let keynote = AppTrigger(bundleID: "com.apple.iWork.Keynote", name: "Keynote", frontmostOnly: true)

    @Test func nothingMeansSleep() {
        #expect(KeepAwakeRules.reason(for: KeepAwakeState(now: now)) == nil)
    }

    @Test func manualIndefiniteAndTimed() {
        #expect(KeepAwakeRules.reason(for: KeepAwakeState(now: now, manualActive: true)) == .manual(until: nil))
        let later = now.addingTimeInterval(60)
        #expect(KeepAwakeRules.reason(for: KeepAwakeState(now: now, manualActive: true, manualUntil: later)) == .manual(until: later))
        // 시간이 지나면 풀린다
        let state = KeepAwakeState(now: now, manualActive: true, manualUntil: now.addingTimeInterval(-1))
        #expect(state.manualExpired)
        #expect(KeepAwakeRules.reason(for: state) == nil)
    }

    @Test func appRunningAndFrontmost() {
        var state = KeepAwakeState(now: now, triggers: [zoom, keynote], runningBundleIDs: ["us.zoom.xos"])
        #expect(KeepAwakeRules.reason(for: state) == .app(zoom))
        // Keynote는 앞에 있을 때만
        state.runningBundleIDs = ["com.apple.iWork.Keynote"]
        #expect(KeepAwakeRules.reason(for: state) == nil)
        state.frontmostBundleID = "com.apple.iWork.Keynote"
        #expect(KeepAwakeRules.reason(for: state) == .app(keynote))
        // 앱 조건을 끄면
        state.triggersEnabled = false
        #expect(KeepAwakeRules.reason(for: state) == nil)
    }

    @Test func manualWinsOverApps() {
        let state = KeepAwakeState(now: now, manualActive: true, triggers: [zoom], runningBundleIDs: ["us.zoom.xos"])
        #expect(KeepAwakeRules.reason(for: state) == .manual(until: nil))
    }

    @Test func powerAndBatteryFloor() {
        var state = KeepAwakeState(now: now, triggers: [zoom], triggersNeedPower: true,
                                   runningBundleIDs: ["us.zoom.xos"], onBattery: true, batteryLevel: 80)
        #expect(KeepAwakeRules.reason(for: state) == nil)
        state.onBattery = false
        #expect(KeepAwakeRules.reason(for: state) == .app(zoom))
        // 배터리가 정한 값 이하면 직접 켠 것도 푼다
        state = KeepAwakeState(now: now, manualActive: true, onBattery: true, batteryLevel: 10, batteryFloor: 10)
        #expect(state.batteryTooLow)
        #expect(KeepAwakeRules.reason(for: state) == nil)
        // 전원에 연결돼 있으면 상관없다
        state.onBattery = false
        #expect(KeepAwakeRules.reason(for: state) == .manual(until: nil))
        // 0은 안 씀
        state = KeepAwakeState(now: now, manualActive: true, onBattery: true, batteryLevel: 3, batteryFloor: 0)
        #expect(KeepAwakeRules.reason(for: state) == .manual(until: nil))
    }

    @Test func untilFromMinutes() {
        #expect(KeepAwakeRules.until(minutes: 0, from: now) == nil)
        #expect(KeepAwakeRules.until(minutes: 30, from: now) == now.addingTimeInterval(1800))
    }
}
