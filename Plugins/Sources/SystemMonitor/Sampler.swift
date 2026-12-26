import AppKit
import Darwin
import IOKit
import SystemMonitorCore

/// 한 번 잰 값 (누적 카운터 그대로. 사용률·속도는 두 번 잰 값의 차이로 계산한다)
struct RawSample {
    var time: Date
    var cpu: CPUTicks
    var cores: [CPUTicks]
    var memoryUsed: UInt64
    var memoryTotal: UInt64
    /// 1 보통, 2 주의, 4 심각
    var memoryPressure: Int
    var swapUsed: UInt64
    var gpuUtilization: Double?
    var networkIn: [String: UInt32]
    var networkOut: [String: UInt32]
    var diskRead: UInt64
    var diskWrite: UInt64
    var diskFree: UInt64
    var diskTotal: UInt64
}

/// 시스템 값 읽기 (권한 없이 읽을 수 있는 것만)
enum Sampler {
    static func sample() -> RawSample {
        let (memoryUsed, memoryTotal) = memory()
        let (networkIn, networkOut) = network()
        let (diskRead, diskWrite) = diskIO()
        let (diskFree, diskTotal) = diskSpace()
        return RawSample(time: Date(), cpu: cpuTotal(), cores: cpuCores(),
                         memoryUsed: memoryUsed, memoryTotal: memoryTotal,
                         memoryPressure: sysctlInt("kern.memorystatus_vm_pressure_level") ?? 1,
                         swapUsed: swapUsed(), gpuUtilization: gpu(),
                         networkIn: networkIn, networkOut: networkOut,
                         diskRead: diskRead, diskWrite: diskWrite, diskFree: diskFree, diskTotal: diskTotal)
    }

    // MARK: CPU

    static func cpuTotal() -> CPUTicks {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return CPUTicks(user: 0, system: 0, idle: 0, nice: 0) }
        return CPUTicks(user: UInt64(info.cpu_ticks.0), system: UInt64(info.cpu_ticks.1),
                        idle: UInt64(info.cpu_ticks.2), nice: UInt64(info.cpu_ticks.3))
    }

    static func cpuCores() -> [CPUTicks] {
        var cpuInfo: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0
        var cpuCount: natural_t = 0
        guard host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &cpuCount, &cpuInfo, &infoCount) == KERN_SUCCESS,
              let cpuInfo else { return [] }
        defer {
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: cpuInfo),
                          vm_size_t(infoCount) * vm_size_t(MemoryLayout<integer_t>.stride))
        }
        return (0..<Int(cpuCount)).map { index in
            let base = Int(CPU_STATE_MAX) * index
            func value(_ state: Int32) -> UInt64 { UInt64(UInt32(bitPattern: cpuInfo[base + Int(state)])) }
            return CPUTicks(user: value(CPU_STATE_USER), system: value(CPU_STATE_SYSTEM),
                            idle: value(CPU_STATE_IDLE), nice: value(CPU_STATE_NICE))
        }
    }

    // MARK: 메모리

    /// 사용 중 = 앱 메모리(내부 - 비울 수 있는 것) + 고정 + 압축 (활성 상태 보기의 "사용된 메모리"와 같은 계산)
    static func memory() -> (used: UInt64, total: UInt64) {
        let total = ProcessInfo.processInfo.physicalMemory
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return (0, total) }
        let page = UInt64(vm_kernel_page_size)
        let app = UInt64(stats.internal_page_count) - min(UInt64(stats.internal_page_count), UInt64(stats.purgeable_count))
        let used = (app + UInt64(stats.wire_count) + UInt64(stats.compressor_page_count)) * page
        return (min(used, total), total)
    }

    static func swapUsed() -> UInt64 {
        var usage = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size
        guard sysctlbyname("vm.swapusage", &usage, &size, nil, 0) == 0 else { return 0 }
        return usage.xsu_used
    }

    static func sysctlInt(_ name: String) -> Int? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
        return Int(value)
    }

    // MARK: GPU

    /// GPU 사용률 0...1 (IOAccelerator의 PerformanceStatistics)
    static func gpu() -> Double? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator) == KERN_SUCCESS else {
            return nil
        }
        defer { IOObjectRelease(iterator) }
        var best: Double?
        while case let entry = IOIteratorNext(iterator), entry != 0 {
            defer { IOObjectRelease(entry) }
            guard let stats = IORegistryEntryCreateCFProperty(entry, "PerformanceStatistics" as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue() as? [String: Any],
                  let value = (stats["Device Utilization %"] ?? stats["GPU Activity(%)"]) as? NSNumber else { continue }
            best = max(best ?? 0, value.doubleValue / 100)
        }
        return best
    }

    // MARK: 네트워크

    /// 물리 인터페이스(en*)마다 받은·보낸 바이트 (32비트라 4GB마다 0으로 돌아간다). VPN(utun)은 같은 데이터를 두 번 세지 않게 뺀다.
    static func network() -> (received: [String: UInt32], sent: [String: UInt32]) {
        var first: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&first) == 0, let first else { return ([:], [:]) }
        defer { freeifaddrs(first) }
        var received: [String: UInt32] = [:], sent: [String: UInt32] = [:]
        for pointer in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let entry = pointer.pointee
            guard let address = entry.ifa_addr, address.pointee.sa_family == UInt8(AF_LINK),
                  case let name = String(cString: entry.ifa_name), name.hasPrefix("en"),
                  let data = entry.ifa_data?.assumingMemoryBound(to: if_data.self).pointee else { continue }
            received[name] = data.ifi_ibytes
            sent[name] = data.ifi_obytes
        }
        return (received, sent)
    }

    // MARK: 디스크

    /// 저장 장치가 읽고 쓴 바이트 (IOBlockStorageDriver 통계)
    static func diskIO() -> (read: UInt64, write: UInt64) {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOBlockStorageDriver"), &iterator) == KERN_SUCCESS else {
            return (0, 0)
        }
        defer { IOObjectRelease(iterator) }
        var read: UInt64 = 0, write: UInt64 = 0
        while case let entry = IOIteratorNext(iterator), entry != 0 {
            defer { IOObjectRelease(entry) }
            guard let stats = IORegistryEntryCreateCFProperty(entry, "Statistics" as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue() as? [String: Any] else { continue }
            read += (stats["Bytes (Read)"] as? NSNumber)?.uint64Value ?? 0
            write += (stats["Bytes (Write)"] as? NSNumber)?.uint64Value ?? 0
        }
        return (read, write)
    }

    static func diskSpace() -> (free: UInt64, total: UInt64) {
        let values = try? URL(filePath: "/").resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey])
        return (UInt64(max(0, values?.volumeAvailableCapacityForImportantUsage ?? 0)),
                UInt64(max(0, values?.volumeTotalCapacity ?? 0)))
    }
}

/// CPU를 많이 쓰는 프로세스 (내 계정 것만 읽힌다)
struct ProcessUsage: Identifiable, Equatable {
    let id: pid_t
    let name: String
    /// 1 = 코어 하나 전부
    let cpu: Double
}

final class ProcessSampler {
    private var previous: [pid_t: UInt64] = [:]
    private var previousTime: Date?
    private let timebase: (numer: UInt64, denom: UInt64) = {
        var info = mach_timebase_info()
        mach_timebase_info(&info)
        return (UInt64(info.numer), UInt64(max(1, info.denom)))
    }()

    /// 지난번과 비교한 상위 `limit`개 (처음 부를 때는 빈 배열)
    func top(_ limit: Int) -> [ProcessUsage] {
        let now = Date()
        let count = proc_listallpids(nil, 0)
        guard count > 0 else { return [] }
        var pids = [pid_t](repeating: 0, count: Int(count) + 64)
        let filled = Int(proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size)))
        var times: [pid_t: UInt64] = [:]
        for pid in pids.prefix(max(0, filled)) where pid > 0 {
            var info = rusage_info_v2()
            let result = withUnsafeMutablePointer(to: &info) {
                $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V2, $0) }
            }
            guard result == 0 else { continue }
            // Apple Silicon에서는 mach 시간 단위 → 나노초
            times[pid] = (info.ri_user_time + info.ri_system_time) * timebase.numer / timebase.denom
        }
        defer {
            previous = times
            previousTime = now
        }
        guard let previousTime else { return [] }
        let seconds = now.timeIntervalSince(previousTime)
        let usages = times.compactMap { pid, nanos -> (pid_t, Double)? in
            guard let old = previous[pid] else { return nil }
            let cpu = MonitorMath.processCPU(oldNanos: old, newNanos: nanos, seconds: seconds)
            return cpu > 0.001 ? (pid, cpu) : nil
        }
        return usages.sorted { $0.1 > $1.1 }.prefix(limit).map { pid, cpu in
            ProcessUsage(id: pid, name: Self.name(of: pid), cpu: cpu)
        }
    }

    func reset() {
        previous = [:]
        previousTime = nil
    }

    private static func name(of pid: pid_t) -> String {
        if let app = NSRunningApplication(processIdentifier: pid), let name = app.localizedName { return name }
        var buffer = [CChar](repeating: 0, count: 256)
        proc_name(pid, &buffer, UInt32(buffer.count))
        let name = String(cString: buffer)
        return name.isEmpty ? "\(pid)" : name
    }
}
