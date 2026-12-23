import Combine
import CoreBluetooth
import ProximityCore

struct DiscoveredDevice: Identifiable, Equatable {
    let id: UUID        // CBPeripheral.identifier
    let name: String?
    var rssi: Int
}

/// 블루투스로 등록한 iPhone이 가까이 오는지 지켜본다.
/// 두 가지를 같은 스캔으로 한다:
/// - 감시: 등록 기기가 가까이 오면 `onDeviceArrived` (판단 규칙은 ProximityTracker)
/// - 찾기: 설정 화면에서 등록할 기기 목록 (`collectsDevices`)
@MainActor
final class PhoneProximityMonitor: NSObject, ObservableObject {
    @Published private(set) var discoveredDevices: [DiscoveredDevice] = []
    @Published private(set) var isRegisteredDeviceNearby = false
    @Published private(set) var lastSeenRegistered: Date?
    /// 블루투스가 꺼져 있거나 권한이 없을 때 설정 화면에 보일 글
    @Published private(set) var bluetoothProblem: String?

    /// 등록 기기가 가까이 왔다 (같은 실행 중 대기 시간·처음 켤 때 규칙을 지난 것만)
    var onDeviceArrived: (() -> Void)?
    /// 주소가 바뀐 등록 기기를 이름으로 다시 찾았을 때 (새 식별자를 저장한다)
    var onRegisteredDeviceMoved: ((UUID) -> Void)?

    private var central: CBCentralManager?
    private var monitoring = false
    private var collecting = false
    private var registeredID: UUID?
    private var registeredName: String?
    private var tracker = ProximityTracker(threshold: ProximityTracker.Range.normal.threshold)
    private var timer: Timer?
    private var lastListUpdate = Date.distantPast

    // MARK: 설정

    func configure(deviceID: UUID?, deviceName: String?, range: ProximityTracker.Range) {
        if deviceID != registeredID { tracker.reset() }
        registeredID = deviceID
        registeredName = deviceName
        tracker.threshold = range.threshold
        publishNearby()
    }

    /// 감시 켜기·끄기 (플러그인이 켜져 있고 기기를 등록했을 때)
    func setMonitoring(_ on: Bool) {
        guard on != monitoring else { return }
        monitoring = on
        if on { tracker.restart() }
        updateScan()
    }

    /// 설정 화면에서 기기를 찾는 동안
    func setCollecting(_ on: Bool) {
        guard on != collecting else { return }
        collecting = on
        if !on { discoveredDevices = [] }
        updateScan()
    }

    var isScanning: Bool { central?.isScanning ?? false }

    // MARK: 스캔

    private var wantsScan: Bool { monitoring || collecting }

    private func updateScan() {
        guard wantsScan else {
            central?.stopScan()
            timer?.invalidate()
            timer = nil
            return
        }
        // 처음 만들 때 macOS가 블루투스 권한을 묻는다 → 실제로 쓸 때만 만든다
        let manager = central ?? CBCentralManager(delegate: self, queue: .main)
        central = manager
        guard manager.state == .poweredOn else { return }   // 준비되면 didUpdateState에서 다시
        if !manager.isScanning {
            // 신호 세기를 계속 받으려면 같은 기기의 광고도 매번 받아야 한다
            manager.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
        }
        if timer == nil {
            let timer = Timer(timeInterval: 5, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.tracker.tick()
                    self.publishNearby()
                }
            }
            timer.tolerance = 1
            RunLoop.main.add(timer, forMode: .common)
            self.timer = timer
        }
    }

    private func publishNearby() {
        if isRegisteredDeviceNearby != tracker.isNearby { isRegisteredDeviceNearby = tracker.isNearby }
    }

    fileprivate func handle(state: CBManagerState) {
        switch state {
        case .poweredOn:
            bluetoothProblem = nil
            updateScan()
        case .poweredOff:
            bluetoothProblem = L("블루투스가 꺼져 있습니다. 제어 센터에서 블루투스를 켜 주세요.")
        case .unauthorized:
            bluetoothProblem = L("블루투스 권한이 없습니다. 시스템 설정 → 개인정보 보호 및 보안 → 블루투스에서 Magic Notch를 켜 주세요.")
        case .unsupported:
            bluetoothProblem = L("이 Mac에서는 블루투스를 쓸 수 없습니다.")
        default:
            break
        }
    }

    fileprivate func handle(id: UUID, name: String?, manufacturerData: Data?, rssi: Int) {
        guard rssi != 127 else { return }
        if collecting, rssi > -85, name != nil || ProximityMatcher.isApple(manufacturerData: manufacturerData) {
            collect(DiscoveredDevice(id: id, name: name, rssi: rssi))
        }
        guard monitoring,
              ProximityMatcher.matches(id: id, name: name, registeredID: registeredID, registeredName: registeredName) else { return }
        if id != registeredID {
            registeredID = id
            onRegisteredDeviceMoved?(id)
        }
        let arrived = tracker.seen(rssi: rssi)
        lastSeenRegistered = tracker.lastSeen
        publishNearby()
        if arrived { onDeviceArrived?() }
    }

    /// 목록은 0.5초에 한 번만 다시 정렬한다 (광고 패킷마다 하지 않게)
    private func collect(_ device: DiscoveredDevice) {
        if let index = discoveredDevices.firstIndex(where: { $0.id == device.id }) {
            discoveredDevices[index].rssi = device.rssi
        } else {
            discoveredDevices.append(device)
        }
        guard Date().timeIntervalSince(lastListUpdate) > 0.5 else { return }
        lastListUpdate = Date()
        discoveredDevices.sort { $0.rssi > $1.rssi }
    }
}

extension PhoneProximityMonitor: CBCentralManagerDelegate {
    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        let state = central.state
        MainActor.assumeIsolated { handle(state: state) }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                                    advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let id = peripheral.identifier
        let name = peripheral.name ?? advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let data = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data
        let rssi = RSSI.intValue
        MainActor.assumeIsolated { handle(id: id, name: name, manufacturerData: data, rssi: rssi) }
    }
}

#if DEBUG
extension PhoneProximityMonitor {
    /// 스토어 그림용 (ProximityDebug.swift)
    func debugSetSample(nearby: Bool, lastSeen: Date) {
        isRegisteredDeviceNearby = nearby
        lastSeenRegistered = lastSeen
    }
}
#endif
