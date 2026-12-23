import AppKit
import MagicNotchKit
import Observation
import SwiftUI

/// 이벤트 사운드 설정 (소리 파일·켜기는 `SoundManager`가 매직 플러그인과 같은 키로 저장한다)
@MainActor
@Observable
final class EventSoundsSettings {
    /// macOS 기본 충전음 끄기. 플러그인이 켜져 있는 동안만 끄고, 플러그인을 끄거나 지우거나 앱을 끝내면 되돌린다.
    var muteSystemChime: Bool { didSet { defaults.set(muteSystemChime, forKey: Self.muteKey); onChange?() } }

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults
    static let muteKey = "eventsounds.muteSystemChime"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // 매직 플러그인에서 충전음을 꺼 두었다면 그대로 이어 간다
        if defaults.object(forKey: Self.muteKey) == nil {
            defaults.set(NativeChimeManager.isDisabled, forKey: Self.muteKey)
        }
        muteSystemChime = defaults.bool(forKey: Self.muteKey)
    }
}

/// 이벤트 사운드 플러그인 (예전 매직의 사운드): 충전기·배터리·Thunderbolt/USB·잠자기 때 소리를 낸다
@objc(EventSoundsPlugin)
final class EventSoundsPlugin: NSObject, MagicNotchPlugin {
    private let host: any PluginHost
    private let soundManager = SoundManager()
    private let settings = EventSoundsSettings()
    private let powerMonitor = PowerMonitor()
    private let deviceMonitor = DeviceMonitor()
    private let displayMonitor = DisplayMonitor()
    private var monitorsStarted = false
    private var running = false
    /// 이 플러그인이 macOS 충전음을 꺼 두었는지
    private var mutedChime = false

    init(host: any PluginHost) {
        self.host = host
        super.init()
        settings.onChange = { [weak self] in self?.applyChime(userChanged: true) }
    }

    func start() {
        running = true
        startMonitors()
        applyChime()
    }

    /// 전원·기기·잠자기 알림 감시는 멈추기를 지원하지 않아 켜 둔 채 소리만 막는다 (이벤트 방식이라 비용이 거의 없다).
    func stop() {
        running = false
        applyChime()
    }

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "eventsounds", title: L("이벤트 사운드"), symbol: "speaker.wave.2") { [soundManager, settings] in
            AnyView(SoundSettingsView(soundManager: soundManager, settings: settings))
        }]
    }

    /// 충전음 끄기는 플러그인이 켜져 있는 동안만 (끄면 macOS 기본값으로 되돌린다)
    private func applyChime(userChanged: Bool = false) {
        let wantsMute = running && settings.muteSystemChime
        if wantsMute, !NativeChimeManager.isDisabled {
            NativeChimeManager.disable()
            mutedChime = true
        } else if wantsMute {
            mutedChime = true
        } else if NativeChimeManager.isDisabled, mutedChime || (running && userChanged && !settings.muteSystemChime) {
            // 이번 실행에서 이 플러그인이 끈 것만 되돌린다 (켜진 적 없이 멈추거나 지울 때는 시스템 설정을 건드리지 않는다).
            // 켜져 있는 동안 사용자가 끄기를 풀면, 예전 매직이 꺼 둔 충전음도 되돌린다.
            NativeChimeManager.enable()
            mutedChime = false
        }
    }

    private func startMonitors() {
        guard !monitorsStarted else { return }
        monitorsStarted = true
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
        guard running else { return }
        soundManager.playSound(for: event)
    }
}
