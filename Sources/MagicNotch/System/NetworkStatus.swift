import Foundation
import MagicNotchCore
import Network
import Observation

/// 인터넷 연결 종류와 VPN 상태 (권한 필요 없음)
@MainActor
@Observable
final class NetworkStatusService {
    enum Connection: Equatable {
        case offline, wifi, wired, cellular, other

        var title: String {
            switch self {
            case .offline: String(localized: "오프라인")
            case .wifi: "Wi-Fi"
            case .wired: String(localized: "유선")
            case .cellular: String(localized: "핫스팟")
            case .other: String(localized: "연결됨")
            }
        }

        var symbolName: String {
            switch self {
            case .offline: "wifi.slash"
            case .wifi: "wifi"
            case .wired: "cable.connector"
            case .cellular: "antenna.radiowaves.left.and.right"
            case .other: "network"
            }
        }
    }

    enum Change {
        case connection(Connection, previous: Connection)
        case vpn(Bool)
    }

    private(set) var connection: Connection = .other
    private(set) var isVPNActive = false

    @ObservationIgnored var onChange: ((Change) -> Void)?
    @ObservationIgnored private let monitor = NWPathMonitor()
    @ObservationIgnored private var hasInitialState = false

    func start() {
        monitor.pathUpdateHandler = { [weak self] path in
            let connection = Self.connection(for: path)
            let vpn = Self.detectVPN()
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.apply(connection, vpn: vpn) }
            }
        }
        monitor.start(queue: DispatchQueue(label: "app.magicnotch.network", qos: .utility))
    }

    private func apply(_ newConnection: Connection, vpn: Bool) {
        let previous = connection
        let wasVPN = isVPNActive
        connection = newConnection
        isVPNActive = vpn
        guard hasInitialState else {
            hasInitialState = true
            return
        }
        if previous != newConnection { onChange?(.connection(newConnection, previous: previous)) }
        if wasVPN != vpn { onChange?(.vpn(vpn)) }
    }

    nonisolated private static func connection(for path: NWPath) -> Connection {
        guard path.status == .satisfied else { return .offline }
        if path.usesInterfaceType(.wifi) { return .wifi }
        if path.usesInterfaceType(.wiredEthernet) { return .wired }
        if path.usesInterfaceType(.cellular) { return .cellular }
        return .other
    }

    /// 터널 인터페이스(utun·ipsec·ppp 등)에 IPv4 주소나 인터넷용 IPv6 주소가 있으면 VPN으로 본다.
    /// macOS는 VPN이 없어도 시스템용 utun을 여러 개 띄우지만, 그건 링크 로컬 IPv6만 갖는다.
    /// Xcode가 iPhone·iPad와 연결하는 터널은 사설 IPv6(fd…)를 가지므로 그것도 뺀다.
    nonisolated static func detectVPN() -> Bool {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0 else { return false }
        defer { freeifaddrs(list) }
        let prefixes = ["utun", "ipsec", "ppp", "tun", "tap", "wg"]
        var cursor = list
        while let entry = cursor {
            defer { cursor = entry.pointee.ifa_next }
            let name = String(cString: entry.pointee.ifa_name)
            guard prefixes.contains(where: name.hasPrefix), let address = entry.pointee.ifa_addr else { continue }
            switch Int32(address.pointee.sa_family) {
            case AF_INET:
                return true
            case AF_INET6:
                let isGlobal = address.withMemoryRebound(to: sockaddr_in6.self, capacity: 1) { pointer in
                    TunnelAddress.isGlobalIPv6(firstByte: pointer.pointee.sin6_addr.__u6_addr.__u6_addr8.0)
                }
                if isGlobal { return true }
            default:
                continue
            }
        }
        return false
    }
}

// MARK: - 블루투스 기기 배터리

/// AirPods 같은 블루투스 기기의 배터리. 공개 API가 없어 system_profiler 결과를 읽는다 (약 0.2초).
enum BluetoothBattery {
    struct Levels: Equatable {
        var left: Int?
        var right: Int?
        var caseLevel: Int?
        var main: Int?

        /// 피크·홈에 보여줄 짧은 글자
        var summary: String? {
            if let left, let right { return left == right ? "\(left)%" : "L \(left)  R \(right)" }
            if let main { return "\(main)%" }
            if let single = left ?? right { return "\(single)%" }
            return nil
        }

        var lowest: Int? { [left, right, main].compactMap { $0 }.min() }
    }

    static func levels(forDeviceNamed name: String) async -> Levels? {
        await Task.detached(priority: .utility) { () -> Levels? in
            let process = Process()
            process.executableURL = URL(filePath: "/usr/sbin/system_profiler")
            process.arguments = ["SPBluetoothDataType", "-json"]
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice
            do { try process.run() } catch { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return parse(data, deviceName: name)
        }.value
    }

    static func parse(_ data: Data, deviceName: String) -> Levels? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let controllers = root["SPBluetoothDataType"] as? [[String: Any]]
        else { return nil }
        for controller in controllers {
            guard let connected = controller["device_connected"] as? [[String: Any]] else { continue }
            for entry in connected {
                for (name, value) in entry where name == deviceName {
                    guard let info = value as? [String: Any] else { continue }
                    func percent(_ key: String) -> Int? {
                        (info[key] as? String).flatMap { Int($0.trimmingCharacters(in: CharacterSet(charactersIn: "% "))) }
                    }
                    let levels = Levels(
                        left: percent("device_batteryLevelLeft"),
                        right: percent("device_batteryLevelRight"),
                        caseLevel: percent("device_batteryLevelCase"),
                        main: percent("device_batteryLevelMain")
                    )
                    return levels.summary == nil ? nil : levels
                }
            }
        }
        return nil
    }
}
