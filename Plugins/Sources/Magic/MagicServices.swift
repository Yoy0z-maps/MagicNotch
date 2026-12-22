import AppKit
import MagicNotchKit
import Observation

/// MacMagic(mac-magic)에서 가져온 기능 묶음. 기본은 모두 꺼져 있고 설정에서 켠다.
/// (MacMagic은 더 이상 따로 쓰지 않고 이 앱으로 합쳤다. 예전 설정은 처음 실행할 때 가져온다.)
///
/// - 이벤트 사운드: 전원, 배터리, Thunderbolt/USB, 화면·시스템 잠자기
/// - 앱 창 배치: 박수 2번 / 카메라 손 제스처 / iPhone 근접
@MainActor
@Observable
final class MagicServices {
    @ObservationIgnored let soundManager = SoundManager()
    @ObservationIgnored let displayLayout = DisplayLayoutManager()
    @ObservationIgnored let layoutTrigger: LayoutTriggerManager
    @ObservationIgnored let settings: MagicSettings
    @ObservationIgnored private let powerMonitor = PowerMonitor()
    @ObservationIgnored private let deviceMonitor = DeviceMonitor()
    @ObservationIgnored private let displayMonitor = DisplayMonitor()
    @ObservationIgnored private var soundMonitorsStarted = false
    @ObservationIgnored private var displayMonitoringStarted = false

    private(set) var soundsActive = false
    private(set) var layoutActive = false

    /// 앱 배치가 켜지거나 꺼짐 (메뉴·단축키 갱신용)
    @ObservationIgnored var onLayoutActiveChange: ((Bool) -> Void)?

    init(settings: MagicSettings) {
        self.settings = settings
        layoutTrigger = LayoutTriggerManager(displayLayout: displayLayout)
    }

    func start() {
        settings.onChange = { [weak self] in self?.apply() }
        apply()
    }

    /// 플러그인 끄기: 앱 배치·소리를 모두 멈춘다. 전원·기기 알림 감시는 켜 둔 채 소리만 막는다
    /// (이벤트 방식이라 비용이 거의 없고, 감시 객체가 멈추기를 지원하지 않는다).
    func stop() {
        settings.onChange = nil
        soundsActive = false
        if layoutActive {
            layoutTrigger.stop()
            layoutActive = false
            onLayoutActiveChange?(false)
        }
    }

    /// 설정에 맞춰 켜고 끈다
    private func apply() {
        let sounds = settings.soundsEnabled
        if sounds, !soundMonitorsStarted {
            startSoundMonitors()
        }
        soundsActive = sounds

        let layout = settings.layoutEnabled
        if layout != layoutActive {
            if layout {
                if !displayMonitoringStarted {
                    displayLayout.startMonitoring()
                    displayMonitoringStarted = true
                }
                layoutTrigger.start()
            } else {
                layoutTrigger.stop()
            }
            layoutActive = layout
            onLayoutActiveChange?(layout)
        }
    }

    /// 전원·기기·잠자기 알림은 모두 이벤트 방식이라 켜 둔 뒤에는 비용이 거의 없다. 끌 때는 소리만 막는다.
    private func startSoundMonitors() {
        soundMonitorsStarted = true

        powerMonitor.onChargerConnected    = { [weak self] in self?.play(.chargerConnected) }
        powerMonitor.onChargerDisconnected = { [weak self] in self?.play(.chargerDisconnected) }
        powerMonitor.onBatteryLow20        = { [weak self] in self?.play(.batteryLow20) }
        powerMonitor.onBatteryLow10        = { [weak self] in self?.play(.batteryLow10) }
        powerMonitor.onBatteryFull         = { [weak self] in self?.play(.batteryFull) }
        powerMonitor.start()

        deviceMonitor.onDeviceConnected    = { [weak self] in self?.play(.deviceConnected) }
        deviceMonitor.onDeviceDisconnected = { [weak self] in self?.play(.deviceDisconnected) }
        deviceMonitor.start()

        displayMonitor.onScreenWake  = { [weak self] in self?.play(.screenWake) }
        displayMonitor.onScreenSleep = { [weak self] in self?.play(.screenSleep) }
        displayMonitor.onSystemSleep = { [weak self] in self?.play(.systemSleep) }
        displayMonitor.start()
    }

    private func play(_ event: SoundEvent) {
        guard soundsActive else { return }
        soundManager.playSound(for: event)
    }
}
