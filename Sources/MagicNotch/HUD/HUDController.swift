import AppKit

/// 볼륨·밝기 HUD.
///
/// - 시스템 HUD 대신 쓰기(손쉬운 사용 권한 필요): 볼륨·밝기 키를 가로채서 직접 값을 바꾸고 노치에 표시.
///   시스템 HUD는 뜨지 않는다. 우리가 처리할 수 없는 경우(볼륨 조절이 안 되는 HDMI 등)는 시스템에 넘긴다.
/// - 권한이 없거나 끈 경우: 볼륨이 바뀌는 것을 CoreAudio로 지켜보다가 노치에 같이 표시한다.
@MainActor
final class HUDController {
    private let audio: AudioOutputService
    private let settings: AppSettings
    private let show: (NotchPeek) -> Void
    private var tap: MediaKeyTap?
    private var retryTimer: Timer?
    private var observer: NSObjectProtocol?

    /// 지금 시스템 HUD를 대신하고 있는지
    var isReplacingSystemHUD: Bool { tap?.isRunning ?? false }

    init(audio: AudioOutputService, settings: AppSettings, show: @escaping (NotchPeek) -> Void) {
        self.audio = audio
        self.settings = settings
        self.show = show
    }

    func start() {
        audio.onVolumeChange = { [weak self] _ in
            guard let self, self.settings.hudEnabled else { return }
            self.showVolume()
        }
        observer = NotificationCenter.default.addObserver(forName: .magicNotchHUDSettingsChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateTap() }
        }
        updateTap()
    }

    /// 설정과 권한에 맞춰 키 가로채기를 켜고 끈다. 권한이 나중에 생길 수 있어 5초마다 다시 시도.
    private func updateTap() {
        let wanted = settings.hudEnabled && settings.replaceSystemHUD
        guard wanted else {
            tap?.stop()
            retryTimer?.invalidate()
            retryTimer = nil
            return
        }
        if tap == nil {
            tap = MediaKeyTap { [weak self] press in
                MainActor.assumeIsolated { self?.handle(press) ?? false }
            }
        }
        if tap?.start() == true {
            retryTimer?.invalidate()
            retryTimer = nil
        } else if retryTimer == nil {
            retryTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.updateTap() }
            }
        }
    }

    // MARK: 키 처리

    /// true면 시스템으로 보내지 않는다
    private func handle(_ press: MediaKeyTap.Press) -> Bool {
        guard settings.hudEnabled, settings.replaceSystemHUD else { return false }
        // ⌥⇧ 를 누르면 시스템처럼 1/4 칸씩
        let fine = press.modifiers.contains(.option) && press.modifiers.contains(.shift)
        let step: Float = fine ? 1.0 / 64 : 1.0 / 16

        switch press.key {
        case .soundUp, .soundDown:
            guard audio.canSetVolume else { return false }
            if press.isDown {
                let direction: Float = press.key == .soundUp ? 1 : -1
                let current = audio.isMuted && direction > 0 ? 0 : audio.volume
                let snapped = ((current / step).rounded() + direction) * step
                audio.setVolume(snapped)
                showVolume()
            }
            return true

        case .mute:
            guard audio.device != nil else { return false }
            if press.isDown, !press.isRepeat {
                audio.setMuted(!audio.isMuted)
                showVolume()
            }
            return true

        case .brightnessUp, .brightnessDown:
            guard let display = DisplayBrightness.builtInDisplayID,
                  let current = DisplayBrightness.get(display)
            else { return false }
            if press.isDown {
                let direction: Float = press.key == .brightnessUp ? 1 : -1
                let snapped = min(max(((current / step).rounded() + direction) * step, 0), 1)
                guard DisplayBrightness.set(display, snapped) else { return false }
                showBrightness(snapped)
            }
            return true

        case .play, .next, .previous:
            return false
        }
    }

    // MARK: 표시

    private func showVolume() {
        show(NotchPeek(
            kind: .volume,
            symbol: audio.symbolName,
            tint: .white,
            progress: audio.isMuted ? 0 : Double(audio.volume)
        ))
    }

    private func showBrightness(_ value: Float) {
        show(NotchPeek(
            kind: .brightness,
            symbol: value < 0.5 ? "sun.min.fill" : "sun.max.fill",
            tint: .yellow,
            progress: Double(value)
        ))
    }
}
