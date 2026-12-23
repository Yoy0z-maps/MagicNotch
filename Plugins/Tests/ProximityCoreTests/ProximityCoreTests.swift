import Foundation
import Testing
@testable import ProximityCore

@Suite struct ProximityTrackerTests {
    let t0 = Date(timeIntervalSinceReferenceDate: 1_000_000)

    @Test func alreadyNearbyWhenStartingDoesNotTrigger() {
        var tracker = ProximityTracker(threshold: -75, now: t0)
        let r1 = tracker.seen(rssi: -60, now: t0.addingTimeInterval(2))
        #expect(!r1)
        #expect(tracker.isNearby)
    }

    @Test func arrivalAfterGraceTriggersOnce() {
        var tracker = ProximityTracker(threshold: -75, now: t0)
        let r2 = tracker.seen(rssi: -70, now: t0.addingTimeInterval(30))
        #expect(r2)
        let r3 = tracker.seen(rssi: -70, now: t0.addingTimeInterval(31))
        #expect(!r3)
    }

    @Test func weakSignalIsIgnoredUntilNear() {
        var tracker = ProximityTracker(threshold: -75, now: t0)
        let r4 = tracker.seen(rssi: -80, now: t0.addingTimeInterval(30))
        #expect(!r4)
        #expect(!tracker.isNearby)
        let r5 = tracker.seen(rssi: 127, now: t0.addingTimeInterval(31))
        #expect(!r5)
    }

    @Test func flappingSignalDoesNotRetrigger() {
        var tracker = ProximityTracker(threshold: -75, now: t0)
        let r6 = tracker.seen(rssi: -74, now: t0.addingTimeInterval(30))
        #expect(r6)
        // 기준 근처에서 흔들려도 (−84까지는) 계속 근처
        for i in 0..<20 {
            _ = tracker.seen(rssi: i.isMultiple(of: 2) ? -82 : -76, now: t0.addingTimeInterval(31 + Double(i) * 5))
            tracker.tick(now: t0.addingTimeInterval(31 + Double(i) * 5))
        }
        #expect(tracker.isNearby)
    }

    @Test func leavingAndComingBackRespectsCooldown() {
        var tracker = ProximityTracker(threshold: -75, now: t0)
        let r7 = tracker.seen(rssi: -60, now: t0.addingTimeInterval(30))
        #expect(r7)
        tracker.tick(now: t0.addingTimeInterval(30 + 61))
        #expect(!tracker.isNearby)
        // 5분 뒤 돌아옴 → 대기 시간(10분) 안이라 실행하지 않음
        let r8 = tracker.seen(rssi: -60, now: t0.addingTimeInterval(30 + 300))
        #expect(!r8)
        tracker.tick(now: t0.addingTimeInterval(30 + 300 + 61))
        // 20분 뒤 돌아옴 → 실행
        let r9 = tracker.seen(rssi: -60, now: t0.addingTimeInterval(30 + 1200))
        #expect(r9)
    }

    @Test func restartKeepsNearbyState() {
        var tracker = ProximityTracker(threshold: -75, now: t0)
        let r10 = tracker.seen(rssi: -60, now: t0.addingTimeInterval(30))
        #expect(r10)
        tracker.restart(now: t0.addingTimeInterval(40))
        let r11 = tracker.seen(rssi: -60, now: t0.addingTimeInterval(60))
        #expect(!r11)
    }

    @Test func ranges() {
        #expect(ProximityTracker.Range.near.threshold > ProximityTracker.Range.normal.threshold)
        #expect(ProximityTracker.Range.normal.threshold > ProximityTracker.Range.far.threshold)
    }
}

@Suite struct ProximityMatcherTests {
    let registered = UUID()

    @Test func sameIdentifierMatches() {
        #expect(ProximityMatcher.matches(id: registered, name: nil, registeredID: registered, registeredName: nil))
    }

    @Test func rotatedIdentifierMatchesByCustomName() {
        #expect(ProximityMatcher.matches(id: UUID(), name: "민수의 iPhone", registeredID: registered, registeredName: "민수의 iPhone"))
        #expect(!ProximityMatcher.matches(id: UUID(), name: "지수의 iPhone", registeredID: registered, registeredName: "민수의 iPhone"))
    }

    @Test func genericNamesNeverMatchByName() {
        #expect(!ProximityMatcher.matches(id: UUID(), name: "iPhone", registeredID: registered, registeredName: "iPhone"))
        #expect(!ProximityMatcher.matches(id: UUID(), name: nil, registeredID: registered, registeredName: nil))
        #expect(!ProximityMatcher.matches(id: UUID(), name: "x", registeredID: nil, registeredName: "x"))
    }

    @Test func appleManufacturerData() {
        #expect(ProximityMatcher.isApple(manufacturerData: Data([0x4C, 0x00, 0x10, 0x05])))
        #expect(!ProximityMatcher.isApple(manufacturerData: Data([0x06, 0x00, 0x01])))
        #expect(!ProximityMatcher.isApple(manufacturerData: nil))
    }
}
