import CoreAudio
import AudioToolbox
import Observation

/// 기본 출력 장치의 볼륨·음소거·이름·연결 방식을 CoreAudio로 읽고 쓴다. (권한 필요 없음)
@MainActor
@Observable
final class AudioOutputService {
    enum Transport: Equatable {
        case builtIn, bluetooth, usb, hdmi, airPlay, other
    }

    struct Device: Equatable {
        var id: AudioDeviceID
        var name: String
        var transport: Transport
    }

    private(set) var device: Device?
    private(set) var volume: Float = 0
    private(set) var isMuted = false
    /// 블루투스 기기 배터리 (system_profiler에서 가져옴)
    private(set) var bluetoothBattery: BluetoothBattery.Levels?

    /// 볼륨이나 음소거가 바뀜 (키, 제어 센터, 다른 앱 어디서든)
    @ObservationIgnored var onVolumeChange: ((AudioOutputService) -> Void)?
    /// 기본 출력 장치가 바뀜 (새 장치, 이전 장치)
    @ObservationIgnored var onDeviceChange: ((Device, Device?) -> Void)?

    @ObservationIgnored private var deviceListeners: [(AudioObjectID, AudioObjectPropertyAddress, AudioObjectPropertyListenerBlock)] = []

    private static let volumeAddress = AudioObjectPropertyAddress(
        mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
        mScope: kAudioDevicePropertyScopeOutput,
        mElement: kAudioObjectPropertyElementMain
    )
    private static let muteAddress = AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyMute,
        mScope: kAudioDevicePropertyScopeOutput,
        mElement: kAudioObjectPropertyElementMain
    )

    func start() {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            MainActor.assumeIsolated { self?.reloadDevice(notify: true) }
        }
        AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, .main, block)
        reloadDevice(notify: false)
    }

    // MARK: 장치

    private func reloadDevice(notify: Bool) {
        for (object, address, block) in deviceListeners {
            var address = address
            AudioObjectRemovePropertyListenerBlock(object, &address, .main, block)
        }
        deviceListeners.removeAll()

        guard let id = Self.defaultOutputDeviceID() else {
            device = nil
            return
        }
        let old = device
        let new = Device(id: id, name: Self.name(of: id), transport: Self.transport(of: id))
        device = new
        if new.id != old?.id { bluetoothBattery = nil }

        for address in [Self.volumeAddress, Self.muteAddress] {
            var address = address
            guard AudioObjectHasProperty(id, &address) else { continue }
            let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                MainActor.assumeIsolated { self?.readVolume(notify: true) }
            }
            if AudioObjectAddPropertyListenerBlock(id, &address, .main, block) == noErr {
                deviceListeners.append((id, address, block))
            }
        }
        readVolume(notify: false)

        if notify, new.id != old?.id {
            onDeviceChange?(new, old)
        }
    }

    func setBluetoothBattery(_ levels: BluetoothBattery.Levels?) {
        bluetoothBattery = levels
    }

    // MARK: 볼륨

    private func readVolume(notify: Bool) {
        guard let id = device?.id else { return }
        let oldVolume = volume
        let oldMuted = isMuted

        var address = Self.volumeAddress
        var value = Float32(0)
        var size = UInt32(MemoryLayout<Float32>.size)
        if AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr {
            volume = value
        }
        var muteAddress = Self.muteAddress
        var muted = UInt32(0)
        size = UInt32(MemoryLayout<UInt32>.size)
        if AudioObjectHasProperty(id, &muteAddress),
           AudioObjectGetPropertyData(id, &muteAddress, 0, nil, &size, &muted) == noErr {
            isMuted = muted != 0
        }

        if notify, abs(oldVolume - volume) > 0.001 || oldMuted != isMuted {
            onVolumeChange?(self)
        }
    }

    /// 볼륨을 바꿀 수 있는 장치인지 (HDMI 등은 못 바꾸는 경우가 많다)
    var canSetVolume: Bool {
        guard let id = device?.id else { return false }
        var address = Self.volumeAddress
        var settable = DarwinBoolean(false)
        return AudioObjectHasProperty(id, &address)
            && AudioObjectIsPropertySettable(id, &address, &settable) == noErr
            && settable.boolValue
    }

    @discardableResult
    func setVolume(_ newValue: Float) -> Bool {
        guard let id = device?.id else { return false }
        let clamped = min(max(newValue, 0), 1)
        if isMuted, clamped > 0 { setMuted(false) }
        var address = Self.volumeAddress
        var value = Float32(clamped)
        let status = AudioObjectSetPropertyData(id, &address, 0, nil, UInt32(MemoryLayout<Float32>.size), &value)
        if status == noErr { volume = clamped }
        return status == noErr
    }

    @discardableResult
    func setMuted(_ muted: Bool) -> Bool {
        guard let id = device?.id else { return false }
        var address = Self.muteAddress
        guard AudioObjectHasProperty(id, &address) else { return false }
        var value = UInt32(muted ? 1 : 0)
        let status = AudioObjectSetPropertyData(id, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &value)
        if status == noErr { isMuted = muted }
        return status == noErr
    }

    /// HUD 아이콘
    var symbolName: String {
        if isMuted || volume < 0.001 { return "speaker.slash.fill" }
        if volume < 0.34 { return "speaker.wave.1.fill" }
        if volume < 0.67 { return "speaker.wave.2.fill" }
        return "speaker.wave.3.fill"
    }

    // MARK: CoreAudio 조회

    private static func defaultOutputDeviceID() -> AudioDeviceID? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var id = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &id)
        return status == noErr && id != 0 ? id : nil
    }

    private static func name(of id: AudioDeviceID) -> String {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioObjectPropertyName,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var name: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &name) == noErr,
              let value = name?.takeRetainedValue()
        else { return String(localized: "출력 장치") }
        return value as String
    }

    private static func transport(of id: AudioDeviceID) -> Transport {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyTransportType,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var type = UInt32(0)
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &type) == noErr else { return .other }
        switch type {
        case kAudioDeviceTransportTypeBuiltIn: return .builtIn
        case kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE: return .bluetooth
        case kAudioDeviceTransportTypeUSB: return .usb
        case kAudioDeviceTransportTypeHDMI, kAudioDeviceTransportTypeDisplayPort: return .hdmi
        case kAudioDeviceTransportTypeAirPlay: return .airPlay
        default: return .other
        }
    }
}

extension AudioOutputService.Device {
    /// 장치 이름에 맞는 SF Symbol
    var symbolName: String {
        let lower = name.lowercased()
        switch transport {
        case .bluetooth:
            if lower.contains("airpods max") { return "airpods.max" }
            if lower.contains("airpods pro") { return "airpods.pro" }
            if lower.contains("airpods") { return "airpods" }
            if lower.contains("beats") { return "beats.headphones" }
            return "headphones"
        case .builtIn: return "laptopcomputer"
        case .hdmi: return "tv.fill"
        case .airPlay: return "airplayaudio"
        case .usb, .other: return "hifispeaker.fill"
        }
    }
}
