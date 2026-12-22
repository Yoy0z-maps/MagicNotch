import CoreBluetooth
import Combine

struct DiscoveredDevice: Identifiable {
    let id: UUID        // CBPeripheral.identifier — stable across sessions on the same Mac
    let name: String
    var rssi: Int
}

/// CoreBluetooth-based BLE scanner that detects a registered phone nearby.
///
/// Two modes share the same underlying scan:
/// - **Discovery**: populate `discoveredDevices` so the user can pick a device to register.
/// - **Monitoring**: silently watch for the registered device and fire `onDeviceArrived`.
class PhoneProximityMonitor: NSObject, ObservableObject {

    // MARK: - Published state

    /// Nearby BLE devices (RSSI > -85), sorted strongest-first. Updated during scanning.
    @Published var discoveredDevices: [DiscoveredDevice] = []
    @Published var isScanning = false
    /// True while the registered device has been seen recently.
    @Published var isRegisteredDeviceNearby = false

    // MARK: - Callbacks

    var onDeviceArrived: (() -> Void)?

    // MARK: - Private

    /// Magic Notch: 처음 스캔할 때 만든다. 만들자마자 블루투스 권한을 묻기 때문에, 근접 감지를 켜기 전에는 만들지 않는다.
    private var centralManager: CBCentralManager?
    /// 블루투스가 아직 준비되지 않았어도 스캔하려는 상태 (준비되면 시작)
    private var wantsScanning = false
    /// 설정 화면에서 기기를 찾는 중일 때만 목록을 갱신한다 (광고 패킷마다 목록을 정렬하지 않도록)
    var collectsDevices = false
    private var lastSeenRegistered = Date.distantPast
    /// Stable UUID of the phone the user registered.
    private(set) var registeredDeviceID: UUID?
    /// How long without a BLE advertisement before the device is considered gone.
    private let absenceTimeout: TimeInterval = 20
    private var absenceTimer: Timer?

    // MARK: - Init

    override init() {
        super.init()
    }

    // MARK: - Configuration

    func setRegisteredDevice(id: UUID?, name: String?) {
        registeredDeviceID = id
        if id == nil {
            isRegisteredDeviceNearby = false
            absenceTimer?.invalidate()
        }
    }

    // MARK: - Scanning

    func startScanning() {
        wantsScanning = true
        let manager: CBCentralManager
        if let centralManager {
            manager = centralManager
        } else {
            manager = CBCentralManager(delegate: self, queue: .main)
            centralManager = manager
        }
        guard manager.state == .poweredOn, !isScanning else { return }
        isScanning = true
        manager.scanForPeripherals(
            withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: true]
        )
    }

    func stopScanning() {
        wantsScanning = false
        centralManager?.stopScan()
        isScanning = false
        discoveredDevices = []
        absenceTimer?.invalidate()
        absenceTimer = nil
        isRegisteredDeviceNearby = false
    }
}

// MARK: - CBCentralManagerDelegate

extension PhoneProximityMonitor: CBCentralManagerDelegate {

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        print("[ProximityMonitor] BT state: \(central.state.rawValue)")
        if central.state == .poweredOn && wantsScanning {
            print("[ProximityMonitor] BT 준비됨 — 스캔 시작")
            isScanning = false
            startScanning()
        } else if central.state != .poweredOn {
            isScanning = false
        }
    }

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any],
                        rssi RSSI: NSNumber) {
        let rssi = RSSI.intValue
        // 127 = RSSI not available; ignore very weak signals
        guard rssi != 127, rssi > -85 else { return }

        if collectsDevices {
            let name = peripheral.name ?? String(localized: "알 수 없는 기기")
            let device = DiscoveredDevice(id: peripheral.identifier, name: name, rssi: rssi)
            if let idx = discoveredDevices.firstIndex(where: { $0.id == peripheral.identifier }) {
                discoveredDevices[idx] = device
            } else {
                discoveredDevices.append(device)
            }
            discoveredDevices.sort { $0.rssi > $1.rssi }
        }

        // Proximity check for registered device (-75 dBm ≈ same room)
        guard let registeredID = registeredDeviceID,
              peripheral.identifier == registeredID,
              rssi > -75 else { return }

        // 광고 패킷마다 타이머를 새로 만들지 않고, 마지막으로 본 시각만 기록해 5초마다 확인한다
        lastSeenRegistered = Date()
        if absenceTimer == nil {
            let timer = Timer(timeInterval: 5, repeats: true) { [weak self] timer in
                guard let self else { timer.invalidate(); return }
                if Date().timeIntervalSince(self.lastSeenRegistered) > self.absenceTimeout {
                    self.isRegisteredDeviceNearby = false
                    timer.invalidate()
                    self.absenceTimer = nil
                }
            }
            timer.tolerance = 1
            RunLoop.main.add(timer, forMode: .common)
            absenceTimer = timer
        }

        guard !isRegisteredDeviceNearby else { return }
        print("[ProximityMonitor] 등록 기기 감지! RSSI=\(rssi) → onDeviceArrived 호출")
        isRegisteredDeviceNearby = true
        onDeviceArrived?()
    }
}
