import BatteryCore
import Foundation
import IOKit
import IOKit.ps
import SMCRead

/// 배터리 값 읽기. 모두 읽기 전용이며 관리자 권한이 필요 없다.
enum BatteryReader {
    static func read() -> BatteryStatus? {
        let info = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let sources = IOPSCopyPowerSourcesList(info).takeRetainedValue() as [CFTypeRef]
        guard let battery = sources.lazy.compactMap({ source -> [String: Any]? in
            guard let description = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  description[kIOPSTypeKey] as? String == kIOPSInternalBatteryType else { return nil }
            return description
        }).first else { return nil }

        let current = battery[kIOPSCurrentCapacityKey] as? Int ?? 0
        let maximum = max(1, battery[kIOPSMaxCapacityKey] as? Int ?? 100)
        func minutes(_ key: String) -> Int? {
            guard let value = battery[key] as? Int, value > 0 else { return nil }
            return value
        }
        var status = BatteryStatus(
            level: Int((Double(current) / Double(maximum) * 100).rounded()),
            isCharging: battery[kIOPSIsChargingKey] as? Bool ?? false,
            isPluggedIn: battery[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue,
            isFullyCharged: battery[kIOPSIsChargedKey] as? Bool ?? false,
            minutesToEmpty: minutes(kIOPSTimeToEmptyKey),
            minutesToFull: minutes(kIOPSTimeToFullChargeKey),
            lowPowerMode: ProcessInfo.processInfo.isLowPowerModeEnabled)

        // 자세한 값은 AppleSmartBattery 레지스트리에서
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        if service != 0 {
            defer { IOObjectRelease(service) }
            var unmanaged: Unmanaged<CFMutableDictionary>?
            if IORegistryEntryCreateCFProperties(service, &unmanaged, kCFAllocatorDefault, 0) == KERN_SUCCESS,
               let registry = unmanaged?.takeRetainedValue() as? [String: Any] {
                status.cycleCount = registry["CycleCount"] as? Int
                status.designCycleCount = registry["DesignCycleCount9C"] as? Int
                let data = registry["BatteryData"] as? [String: Any]
                status.designCapacity = (data?["DesignCapacity"] ?? registry["DesignCapacity"]) as? Int
                status.nominalCapacity = (data?["NominalChargeCapacity"] ?? registry["NominalChargeCapacity"]) as? Int
                if status.isPluggedIn, let adapter = registry["AdapterDetails"] as? [String: Any] {
                    status.adapterWatts = adapter["Watts"] as? Int
                    status.adapterName = (adapter["Name"] as? String)?.trimmingCharacters(in: .whitespaces)
                }
                if let telemetry = registry["PowerTelemetryData"] as? [String: Any],
                   let load = telemetry["SystemLoad"] as? Int, load > 0 {
                    status.systemLoad = Double(load) / 1000
                }
                if let voltage = registry["Voltage"] as? Int, let amperage = registry["Amperage"] as? Int, amperage != 0 {
                    status.batteryPower = Double(voltage) * Double(amperage) / 1_000_000
                }
                if let raw = registry["Temperature"] as? Int, raw > 0 {
                    // 0.01°C 단위 (일부 Mac)
                    status.temperature = Double(raw) / 100
                }
            }
        }
        if status.temperature == nil {
            status.temperature = smcTemperature()
        }
        return status
    }

    /// 배터리 온도 (SMC 읽기 전용). 이상한 값은 버린다.
    static func smcTemperature() -> Double? {
        for key in ["TB0T", "TB1T", "TB2T"] {
            var value = 0.0
            if mn_smc_read_number(key, &value), (5...80).contains(value) { return value }
        }
        return nil
    }

    /// macOS 충전 한도. `pmset -g battlimit`을 읽기만 한다 (바꾸지 않는다).
    static func nativeChargeLimit() async -> Int? {
        await Task.detached(priority: .utility) { () -> Int? in
            let process = Process()
            process.executableURL = URL(filePath: "/usr/bin/pmset")
            process.arguments = ["-g", "battlimit"]
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice
            do { try process.run() } catch { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return ChargeLimitParser.parse(String(decoding: data, as: UTF8.self))
        }.value
    }

    /// macOS가 보여 주는 "최대 용량" (%). 시스템 정보에서 읽고, 실패하면 nil.
    static func systemMaximumCapacity() async -> Int? {
        await Task.detached(priority: .utility) { () -> Int? in
            let process = Process()
            process.executableURL = URL(filePath: "/usr/sbin/system_profiler")
            process.arguments = ["SPPowerDataType", "-json", "-detailLevel", "mini"]
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice
            do { try process.run() } catch { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let entries = root["SPPowerDataType"] as? [[String: Any]] else { return nil }
            for entry in entries {
                if let health = entry["sppower_battery_health_info"] as? [String: Any],
                   let text = health["sppower_battery_health_maximum_capacity"] as? String,
                   let value = Int(text.filter(\.isNumber)) {
                    return value
                }
            }
            return nil
        }.value
    }
}
