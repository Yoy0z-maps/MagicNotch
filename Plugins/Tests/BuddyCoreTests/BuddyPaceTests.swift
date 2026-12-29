import Testing
@testable import BuddyCore

struct BuddyPaceTests {
    @Test func fasterWhenBusier() {
        let intervals = stride(from: 0.0, through: 1.0, by: 0.1).map(BuddyPace.frameInterval)
        #expect(zip(intervals, intervals.dropFirst()).allSatisfy { $0 > $1 })
        #expect(abs(intervals.first! - 0.2) < 0.0001)
        #expect(abs(intervals.last! - 0.04) < 0.0001)
    }

    @Test func outOfRangeUsageStaysInBounds() {
        #expect(BuddyPace.frameInterval(usage: -1) == BuddyPace.frameInterval(usage: 0))
        #expect(BuddyPace.frameInterval(usage: 5) == BuddyPace.frameInterval(usage: 1))
        #expect(BuddyPace.frameInterval(usage: .nan) == BuddyPace.frameInterval(usage: 0))
    }

    @Test func tierRisesAtThreshold() {
        #expect(BuddyTier.tier(for: 0.1, current: .calm) == .calm)
        #expect(BuddyTier.tier(for: 0.2, current: .calm) == .brisk)
        #expect(BuddyTier.tier(for: 0.9, current: .calm) == .blazing)
    }

    @Test func tierDoesNotFlickerAtBoundary() {
        #expect(BuddyTier.tier(for: 0.73, current: .blazing) == .blazing)
        #expect(BuddyTier.tier(for: 0.69, current: .blazing) == .busy)
        #expect(BuddyTier.tier(for: 0.42, current: .blazing) == .busy)
        #expect(BuddyTier.tier(for: 0.0, current: .blazing) == .calm)
        #expect(BuddyTier.tier(for: 0.17, current: .brisk) == .brisk)
    }

    @Test func smoothingMovesTowardSample() {
        #expect(BuddyPace.smoothed(previous: nil, sample: 0.5) == 0.5)
        let next = BuddyPace.smoothed(previous: 0, sample: 1)
        #expect(next > 0.5 && next < 1)
    }
}
