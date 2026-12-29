import AppKit
import BuddyCore
import Observation
import SystemMonitorCore

/// CPU 사용률을 재고, 그에 맞는 속도로 그림을 넘긴다.
@MainActor
@Observable
final class BuddyAnimator {
    static let sampleInterval: TimeInterval = 2

    /// 부드럽게 다듬은 CPU 사용률 0...1 (아직 못 쟀으면 nil)
    private(set) var usage: Double?
    private(set) var tier = BuddyTier.calm

    /// 새 그림을 보일 때마다 (한 바퀴 안의 그림 번호)
    @ObservationIgnored var onFrame: ((Int) -> Void)?
    @ObservationIgnored private var frame = 0
    @ObservationIgnored private var lastTicks: CPUTicks?
    @ObservationIgnored private var sampleTimer: Timer?
    @ObservationIgnored private var frameTimer: Timer?
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var running = false
    /// 화면이 꺼져 있는 동안은 재지도 움직이지도 않는다
    @ObservationIgnored private var screensAsleep = false

    /// 시스템 설정의 "동작 줄이기"가 켜져 있으면 멈춘 그림에 이펙트 단계만 바꾼다
    private var reducesMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    func start() {
        guard !running else { return }
        running = true
        let center = NSWorkspace.shared.notificationCenter
        func observe(_ name: Notification.Name, _ action: @escaping @MainActor (BuddyAnimator) -> Void) {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { if let self { action(self) } }
            })
        }
        observe(NSWorkspace.screensDidSleepNotification) { $0.screensAsleep = true; $0.pause() }
        observe(NSWorkspace.screensDidWakeNotification) { $0.screensAsleep = false; $0.resume() }
        observe(NSWorkspace.accessibilityDisplayOptionsDidChangeNotification) { $0.resume() }
        resume()
    }

    func stop() {
        running = false
        screensAsleep = false
        pause()
        for observer in observers { NSWorkspace.shared.notificationCenter.removeObserver(observer) }
        observers = []
        usage = nil
        tier = .calm
        frame = 0
    }

    /// 설정이 바뀌었을 때 지금 그림을 다시 보인다
    func redraw() {
        if running { onFrame?(frame) }
    }

    private func pause() {
        sampleTimer?.invalidate()
        frameTimer?.invalidate()
        sampleTimer = nil
        frameTimer = nil
        lastTicks = nil
    }

    private func resume() {
        guard running, !screensAsleep else { return }
        pause()
        lastTicks = .now()
        let timer = Timer(timeInterval: Self.sampleInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.sample() }
        }
        timer.tolerance = 0.3
        // .common: 메뉴를 열어 둔 동안에도 움직인다
        RunLoop.main.add(timer, forMode: .common)
        sampleTimer = timer
        onFrame?(frame)
        scheduleFrame()
    }

    private func sample() {
        let ticks = CPUTicks.now()
        defer { lastTicks = ticks }
        guard let lastTicks else { return }
        let value = BuddyPace.smoothed(previous: usage, sample: CPUTicks.usage(from: lastTicks, to: ticks))
        usage = value
        let next = BuddyTier.tier(for: value, current: tier)
        if next != tier { tier = next }
        if reducesMotion { onFrame?(frame) }
    }

    private func scheduleFrame() {
        guard !reducesMotion else { return }
        let interval = BuddyPace.frameInterval(usage: usage ?? 0)
        let timer = Timer(timeInterval: interval, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.running else { return }
                self.frame = (self.frame + 1) % BuddyPace.frameCount
                self.onFrame?(self.frame)
                self.scheduleFrame()
            }
        }
        timer.tolerance = interval * 0.1
        RunLoop.main.add(timer, forMode: .common)
        frameTimer = timer
    }

    #if DEBUG
    func debugSample(_ value: Double) {
        usage = value
        tier = BuddyTier.tier(for: value, current: .calm)
    }
    #endif
}

/// 한 번 만든 그림을 한 바퀴 동안 다시 쓴다. 모양을 정하는 값이 바뀌면 비운다.
@MainActor
final class BuddyFrameCache {
    private struct Look: Equatable {
        var character: BuddyCharacter
        var tier: BuddyTier
        var colorful: Bool
        var text: String?
    }

    private var look: Look?
    private var frames: [Int: NSImage] = [:]

    func image(_ character: BuddyCharacter, frame: Int, tier: BuddyTier, colorful: Bool, text: String?) -> NSImage {
        let wanted = Look(character: character, tier: tier, colorful: colorful, text: text)
        if look != wanted {
            look = wanted
            frames = [:]
        }
        if let image = frames[frame] { return image }
        let image = BuddyRenderer.image(character, frame: frame, tier: tier, colorful: colorful, text: text)
        frames[frame] = image
        return image
    }

    func clear() {
        look = nil
        frames = [:]
    }
}
