import AppKit
import Observation
import SwiftUI

/// 키보드 청소 설정 (UserDefaults 키는 "keyclean."으로 시작)
@MainActor
@Observable
final class KeyCleanSettings {
    /// 자동으로 끝내는 시간 (초, 0은 직접 끝낼 때까지)
    var autoStopSeconds: Int { didSet { defaults.set(autoStopSeconds, forKey: "keyclean.autoStopSeconds") } }
    /// 끝내기 버튼을 누르고 있어야 하는 시간 (초)
    var holdSeconds: Double { didSet { defaults.set(holdSeconds, forKey: "keyclean.holdSeconds") } }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["keyclean.autoStopSeconds": 0, "keyclean.holdSeconds": 1.5])
        autoStopSeconds = defaults.integer(forKey: "keyclean.autoStopSeconds")
        holdSeconds = max(0.5, defaults.double(forKey: "keyclean.holdSeconds"))
    }

    static let autoStopChoices = [0, 30, 60, 120, 300]
    static let holdChoices: [Double] = [0.5, 1.0, 1.5, 2.0, 3.0]
    /// 직접 끝내도록 두어도 이 시간이 지나면 끝낸다 (끝내기 버튼을 못 찾는 경우 대비)
    static let safetyLimit: TimeInterval = 15 * 60
}

/// 청소 한 번: 키 입력을 막고 모든 화면에 안내를 띄운다
@MainActor
@Observable
final class KeyCleanSession {
    let settings: KeyCleanSettings
    private(set) var isCleaning = false
    private(set) var startedAt: Date?
    private(set) var endsAt: Date?
    private(set) var blockedCount = 0

    /// 시작·끝 (노치 옆 표시·메뉴)
    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let blocker = KeyBlocker()
    @ObservationIgnored private var windows: [NSWindow] = []
    @ObservationIgnored private var stopTimer: Timer?

    init(settings: KeyCleanSettings) {
        self.settings = settings
        blocker.onBlocked = { [weak self] in
            guard let self else { return }
            blockedCount = blocker.blockedCount
        }
    }

    /// 시작. 손쉬운 사용 권한이 없으면 false
    func start() -> Bool {
        guard !isCleaning else { return true }
        guard blocker.start() else { return false }
        let now = Date()
        isCleaning = true
        startedAt = now
        blockedCount = 0
        let limit = settings.autoStopSeconds > 0 ? TimeInterval(settings.autoStopSeconds) : KeyCleanSettings.safetyLimit
        endsAt = settings.autoStopSeconds > 0 ? now.addingTimeInterval(limit) : nil
        let timer = Timer(fire: now.addingTimeInterval(limit), interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.stop() }
        }
        RunLoop.main.add(timer, forMode: .common)
        stopTimer = timer
        showWindows()
        onChange?()
        return true
    }

    func stop() {
        guard isCleaning else { return }
        blocker.stop()
        stopTimer?.invalidate()
        stopTimer = nil
        for window in windows { window.orderOut(nil) }
        windows = []
        isCleaning = false
        startedAt = nil
        endsAt = nil
        onChange?()
    }

    /// 화면마다 덮개 창 (끝내기 버튼은 마우스가 있는 화면 가운데)
    private func showWindows() {
        for screen in NSScreen.screens {
            let window = OverlayPanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                                      backing: .buffered, defer: false)
            window.level = .screenSaver
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.isReleasedWhenClosed = false
            window.contentView = FirstMouseHostingView(rootView: KeyCleanOverlay(session: self))
            window.setFrame(screen.frame, display: true)
            window.orderFrontRegardless()
            windows.append(window)
        }
        // 마우스가 있는 화면의 창이 클릭을 바로 받게
        let mouse = NSEvent.mouseLocation
        windows.first { $0.frame.contains(mouse) }?.makeKey()
    }
}

/// 테두리 없는 패널도 키 창이 될 수 있게
private final class OverlayPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// 앞에 있지 않은 창에서도 첫 클릭(누르고 있기)을 바로 받는다
private final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

#if DEBUG
extension KeyCleanSession {
    /// 스토어 그림용: 청소 중인 모습 (실제로 키를 막지 않는다)
    func debugShow(blocked: Int, endsIn seconds: TimeInterval?) {
        blockedCount = blocked
        startedAt = Date()
        endsAt = seconds.map { Date().addingTimeInterval($0) }
    }
}
#endif
