import CoreGraphics
import Testing
@testable import WindowSnapCore

@Suite struct WindowLayoutTests {
    /// 1512×982 화면에서 메뉴 막대(37)를 뺀 영역
    let visible = CGRect(x: 0, y: 37, width: 1512, height: 945)
    let window = CGRect(x: 200, y: 200, width: 800, height: 600)

    @Test func halvesAndQuartersTileWithoutGaps() {
        let left = WindowLayout.targetFrame(for: .leftHalf, current: window, visible: visible)!
        let right = WindowLayout.targetFrame(for: .rightHalf, current: window, visible: visible)!
        #expect(left == CGRect(x: 0, y: 37, width: 756, height: 945))
        #expect(left.maxX == right.minX && right.maxX == visible.maxX)
        let top = WindowLayout.targetFrame(for: .topHalf, current: window, visible: visible)!
        let bottom = WindowLayout.targetFrame(for: .bottomHalf, current: window, visible: visible)!
        #expect(top.minY == visible.minY && top.maxY == bottom.minY && bottom.maxY == visible.maxY)
        let bottomRight = WindowLayout.targetFrame(for: .bottomRight, current: window, visible: visible)!
        #expect(bottomRight.maxX == visible.maxX && bottomRight.maxY == visible.maxY)
        #expect(WindowLayout.targetFrame(for: .maximize, current: window, visible: visible) == visible)
    }

    @Test func thirdsCoverTheScreenExactly() {
        let odd = CGRect(x: 100, y: 25, width: 1000, height: 700)
        let thirds = [WindowAction.leftThird, .centerThird, .rightThird].map {
            WindowLayout.targetFrame(for: $0, current: window, visible: odd)!
        }
        #expect(thirds[0].minX == odd.minX && thirds[2].maxX == odd.maxX)
        #expect(thirds[0].maxX == thirds[1].minX && thirds[1].maxX == thirds[2].minX)
        let centerTwo = WindowLayout.targetFrame(for: .centerTwoThirds, current: window, visible: odd)!
        #expect(abs(centerTwo.midX - odd.midX) <= 1)
        let rightTwo = WindowLayout.targetFrame(for: .rightTwoThirds, current: window, visible: odd)!
        #expect(rightTwo.maxX == odd.maxX && rightTwo.minX == thirds[1].minX)
    }

    @Test func centerKeepsSizeAndClamps() {
        let centered = WindowLayout.targetFrame(for: .center, current: window, visible: visible)!
        #expect(centered.size == window.size)
        #expect(abs(centered.midX - visible.midX) <= 1 && abs(centered.midY - visible.midY) <= 1)
        let huge = CGRect(x: 0, y: 0, width: 3000, height: 2000)
        #expect(WindowLayout.targetFrame(for: .center, current: huge, visible: visible)?.size == visible.size)
        #expect(WindowLayout.targetFrame(for: .restore, current: window, visible: visible) == nil)
    }

    @Test func movingToAnotherDisplayKeepsProportions() {
        let external = CGRect(x: 1512, y: -300, width: 2560, height: 1415)
        let left = WindowLayout.targetFrame(for: .leftHalf, current: window, visible: visible)!
        let moved = WindowLayout.move(left, from: visible, to: external)
        #expect(moved == CGRect(x: 1512, y: -300, width: 1280, height: 1415))
        // 화면 밖으로 나가지 않는다
        let edge = WindowLayout.move(CGRect(x: 1400, y: 900, width: 500, height: 400), from: visible, to: external)
        #expect(external.contains(edge))
    }

    @Test func neighborScreensWrapAround() {
        let a = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let b = CGRect(x: 1512, y: -300, width: 2560, height: 1440)
        let c = CGRect(x: -1920, y: 0, width: 1920, height: 1080)
        let screens = [a, b, c]
        #expect(WindowLayout.neighbor(of: a, in: screens, forward: true) == b)
        #expect(WindowLayout.neighbor(of: b, in: screens, forward: true) == c)
        #expect(WindowLayout.neighbor(of: c, in: screens, forward: false) == b)
        #expect(WindowLayout.neighbor(of: a, in: [a], forward: true) == nil)
        #expect(WindowLayout.screen(for: CGRect(x: 1400, y: 100, width: 400, height: 300), in: screens) == b)
        #expect(WindowLayout.screen(for: CGRect(x: 9000, y: 100, width: 10, height: 10), in: screens) == b)
    }

    @Test func flipIsItsOwnInverse() {
        let rect = CGRect(x: 10, y: 20, width: 300, height: 200)
        let flipped = WindowLayout.flip(rect, primaryHeight: 982)
        #expect(flipped == CGRect(x: 10, y: 762, width: 300, height: 200))
        #expect(WindowLayout.flip(flipped, primaryHeight: 982) == rect)
    }

    @Test(arguments: [
        (CGPoint(x: 0, y: 500), WindowAction.leftHalf),
        (CGPoint(x: 1511, y: 500), .rightHalf),
        (CGPoint(x: 700, y: 0), .maximize),
        (CGPoint(x: 0, y: 10), .topLeft),
        (CGPoint(x: 30, y: 0), .topLeft),
        (CGPoint(x: 1511, y: 981), .bottomRight),
        (CGPoint(x: 1490, y: 0), .topRight),
        (CGPoint(x: 200, y: 981), .leftThird),
        (CGPoint(x: 756, y: 981), .centerThird),
        (CGPoint(x: 1300, y: 981), .rightThird),
    ])
    func snapZones(_ point: CGPoint, _ expected: WindowAction) {
        #expect(SnapZone.action(at: point, screen: CGRect(x: 0, y: 0, width: 1512, height: 982)) == expected)
    }

    @Test func noSnapAwayFromEdges() {
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        #expect(SnapZone.action(at: CGPoint(x: 700, y: 400), screen: screen) == nil)
        #expect(SnapZone.action(at: CGPoint(x: 20, y: 400), screen: screen) == nil)
        #expect(SnapZone.action(at: CGPoint(x: 3000, y: 400), screen: screen) == nil)
    }
}
