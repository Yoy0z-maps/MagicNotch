import AppKit
import MagicNotchKit
import Observation
import ProximityCore
import SwiftUI

/// iPhone 근접 감지 설정
@MainActor
@Observable
final class ProximitySettings {
    var deviceID: String? { didSet { store(deviceID, "proximity.deviceID") } }
    var deviceName: String? { didSet { store(deviceName, "proximity.deviceName") } }
    var range: ProximityTracker.Range { didSet { store(range.rawValue, "proximity.range") } }
    var wakeDisplay: Bool { didSet { store(wakeDisplay, "proximity.wakeDisplay") } }
    var openWorkspace: Bool { didSet { store(openWorkspace, "proximity.openWorkspace") } }

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["proximity.range": "normal", "proximity.wakeDisplay": true, "proximity.openWorkspace": true])
        Self.migrateFromMagic(defaults)
        deviceID = defaults.string(forKey: "proximity.deviceID")
        deviceName = defaults.string(forKey: "proximity.deviceName")
        range = ProximityTracker.Range(rawValue: defaults.string(forKey: "proximity.range") ?? "") ?? .normal
        wakeDisplay = defaults.bool(forKey: "proximity.wakeDisplay")
        openWorkspace = defaults.bool(forKey: "proximity.openWorkspace")
    }

    var registeredUUID: UUID? { deviceID.flatMap(UUID.init(uuidString:)) }

    func register(_ device: DiscoveredDevice) {
        deviceName = device.name
        deviceID = device.id.uuidString
    }

    func unregister() {
        deviceID = nil
        deviceName = nil
    }

    private func store(_ value: Any?, _ key: String) {
        if let value { defaults.set(value, forKey: key) } else { defaults.removeObject(forKey: key) }
        onChange?()
    }

    /// 매직 플러그인(앱 배치 설정 안)에 등록해 둔 iPhone을 한 번 가져온다
    private static func migrateFromMagic(_ defaults: UserDefaults) {
        guard !defaults.bool(forKey: "proximity.migrated") else { return }
        defaults.set(true, forKey: "proximity.migrated")
        guard defaults.string(forKey: "proximity.deviceID") == nil,
              let data = defaults.data(forKey: "macmagic.layoutProfile"),
              let old = try? JSONDecoder().decode(OldProfile.self, from: data),
              let id = old.registeredDeviceID else { return }
        defaults.set(id, forKey: "proximity.deviceID")
        if let name = old.registeredDeviceName { defaults.set(name, forKey: "proximity.deviceName") }
    }

    private struct OldProfile: Decodable {
        var registeredDeviceID: String?
        var registeredDeviceName: String?
    }
}

/// iPhone 근접 감지 플러그인 (예전 매직의 근접 감지):
/// 등록한 iPhone이 가까이 오면 화면을 깨우고, 작업 공간 플러그인이 있으면 앱을 정해 둔 자리에 연다.
@objc(ProximityPlugin)
final class ProximityPlugin: NSObject, MagicNotchPlugin {
    private let host: any PluginHost
    let settings = ProximitySettings()
    let monitor = PhoneProximityMonitor()
    private var running = false
    private var unlockObserver: NSObjectProtocol?
    private var unlockDeadline: DispatchWorkItem?

    init(host: any PluginHost) {
        self.host = host
        super.init()
        settings.onChange = { [weak self] in self?.apply() }
        monitor.onDeviceArrived = { [weak self] in self?.arrived() }
        monitor.onRegisteredDeviceMoved = { [weak self] id in self?.settings.deviceID = id.uuidString }
    }

    func start() {
        running = true
        apply()
    }

    func stop() {
        running = false
        monitor.setMonitoring(false)
        monitor.setCollecting(false)
        cancelUnlockWait()
    }

    var settingsPanes: [PluginSettingsPane] {
        [PluginSettingsPane(id: "proximity", title: L("iPhone 근접 감지"), symbol: "iphone.radiowaves.left.and.right") { [settings, monitor] in
            AnyView(ProximitySettingsView(settings: settings, monitor: monitor))
        }]
    }

    private func apply() {
        monitor.configure(deviceID: settings.registeredUUID, deviceName: settings.deviceName, range: settings.range)
        monitor.setMonitoring(running && settings.registeredUUID != nil)
    }

    // MARK: 가까이 왔을 때

    private func arrived() {
        guard running else { return }
        PluginEvent.post("proximity.arrived")
        if settings.wakeDisplay { DisplayWaker.wake() }
        guard settings.openWorkspace else { return }
        if DisplayWaker.isScreenLocked {
            // 잠긴 동안에는 앱을 열거나 창을 옮길 수 없다 → 잠금을 풀면 (3분 안에) 연다
            waitForUnlock()
        } else {
            // 화면이 켜질 시간을 조금 준다
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { Self.openWorkspace() }
        }
    }

    /// 작업 공간 플러그인에 알린다 (설치돼 있지 않으면 아무 일도 없다)
    private static func openWorkspace() {
        PluginEvent.post("workspace.run.proximity")
    }

    private func waitForUnlock() {
        cancelUnlockWait()
        unlockObserver = DistributedNotificationCenter.default().addObserver(
            forName: .init("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.cancelUnlockWait()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { Self.openWorkspace() }
            }
        }
        let deadline = DispatchWorkItem { [weak self] in self?.cancelUnlockWait() }
        unlockDeadline = deadline
        DispatchQueue.main.asyncAfter(deadline: .now() + 180, execute: deadline)
    }

    private func cancelUnlockWait() {
        if let unlockObserver { DistributedNotificationCenter.default().removeObserver(unlockObserver) }
        unlockObserver = nil
        unlockDeadline?.cancel()
        unlockDeadline = nil
    }
}

// MARK: - 설정 화면

struct ProximitySettingsView: View {
    @Bindable var settings: ProximitySettings
    @ObservedObject var monitor: PhoneProximityMonitor
    @State private var searching = false

    /// 작업 공간 플러그인이 불려 있는지 (설치돼 있으면 앱이 시작할 때 불러 둔다)
    private var hasWorkspace: Bool { NSClassFromString("WorkspacePlugin") != nil }

    var body: some View {
        Form {
            if let problem = monitor.bluetoothProblem {
                Section {
                    Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                }
            }

            Section(L("등록된 기기")) {
                if settings.registeredUUID != nil {
                    HStack {
                        Image(systemName: "iphone").foregroundStyle(Color.accentColor)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(settings.deviceName ?? L("이름 없는 Apple 기기")).fontWeight(.medium)
                            Text(statusText).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if monitor.isRegisteredDeviceNearby {
                            Label(L("근처에 있음"), systemImage: "dot.radiowaves.left.and.right")
                                .font(.caption).foregroundStyle(.green)
                        }
                        Button(L("등록 해제")) { settings.unregister() }
                    }
                } else {
                    Label(L("등록된 기기 없음"), systemImage: "iphone.slash").foregroundStyle(.secondary)
                }
            }

            Section {
                if searching {
                    if monitor.discoveredDevices.isEmpty {
                        Text(L("스캔 중…  블루투스가 켜진 기기를 가까이 두세요.")).foregroundStyle(.secondary)
                    }
                    ForEach(monitor.discoveredDevices) { device in
                        HStack {
                            Image(systemName: "iphone").foregroundStyle(.secondary).frame(width: 20)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(device.name ?? L("이름 없는 Apple 기기"))
                                Text(verbatim: "\(device.rssi) dBm").font(.caption2).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if device.id == settings.registeredUUID {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                            } else {
                                Button(L("등록")) {
                                    settings.register(device)
                                    stopSearching()
                                }
                                .controlSize(.small)
                            }
                        }
                    }
                } else {
                    Text(L("스캔을 시작하면 주변 기기가 표시됩니다.")).foregroundStyle(.secondary)
                }
            } header: {
                HStack {
                    Text(L("주변 기기 스캔"))
                    Spacer()
                    Button(searching ? L("스캔 중지") : L("스캔 시작")) {
                        searching ? stopSearching() : startSearching()
                    }
                }
            } footer: {
                Text(L("iPhone의 블루투스를 켜고 Mac 바로 옆에 두세요. 이름이 없는 기기가 여럿이면 신호가 가장 센(숫자가 0에 가까운) 기기를 고르세요."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section(L("가까이 오면")) {
                Picker(L("감지 거리"), selection: $settings.range) {
                    Text(L("아주 가까이 (책상 위)")).tag(ProximityTracker.Range.near)
                    Text(L("같은 방")).tag(ProximityTracker.Range.normal)
                    Text(L("조금 멀리 (문 근처)")).tag(ProximityTracker.Range.far)
                }
                Toggle(L("잠든 화면 깨우기"), isOn: $settings.wakeDisplay)
                VStack(alignment: .leading, spacing: 4) {
                    Toggle(L("작업 공간 열기"), isOn: $settings.openWorkspace)
                    Text(hasWorkspace
                         ? L("작업 공간 플러그인에 정해 둔 앱을 엽니다. 화면이 잠겨 있으면 잠금을 푼 뒤에 엽니다.")
                         : L("작업 공간 플러그인을 설치하면 정해 둔 앱을 열고 자리에 놓습니다. 지금은 화면만 깨웁니다."))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }

            Section {
                Label(L("감지를 켤 때 이미 옆에 있던 iPhone은 '가까이 왔다'로 보지 않습니다. 한 번 실행한 뒤 10분 동안은 다시 실행하지 않습니다."),
                      systemImage: "info.circle")
                Label(L("켜 두는 동안 블루투스로 주변 기기의 신호 세기만 듣습니다. 기기 정보나 위치를 저장하거나 보내지 않습니다."),
                      systemImage: "lock")
            }
            .font(.caption).foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .onDisappear { stopSearching() }
    }

    private var statusText: String {
        guard let seen = monitor.lastSeenRegistered else { return L("이번 실행에서는 아직 보지 못했습니다") }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return L("마지막으로 본 때: \(formatter.localizedString(for: seen, relativeTo: Date()))")
    }

    private func startSearching() {
        searching = true
        monitor.setCollecting(true)
    }

    private func stopSearching() {
        searching = false
        monitor.setCollecting(false)
    }
}
