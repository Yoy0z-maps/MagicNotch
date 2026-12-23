import AppKit
import MagicNotchKit
import Observation
import SystemMonitorCore

/// 접힌 노치 옆에 보일 값
enum MonitorLiveMode: String, CaseIterable, Identifiable {
    case off, cpu, memory, network
    var id: String { rawValue }
}

/// 시스템 모니터 설정 (UserDefaults 키는 "systemmonitor."으로 시작)
@MainActor
@Observable
final class MonitorSettings {
    /// 노치 화면을 볼 때 재는 간격 (초)
    var interval: Double { didSet { save(interval, "interval") } }
    var liveMode: MonitorLiveMode { didSet { save(liveMode.rawValue, "liveMode") } }
    var showProcesses: Bool { didSet { save(showProcesses, "showProcesses") } }

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["systemmonitor.interval": 1.0, "systemmonitor.liveMode": MonitorLiveMode.off.rawValue,
                                     "systemmonitor.showProcesses": true])
        interval = max(1, defaults.double(forKey: "systemmonitor.interval"))
        liveMode = MonitorLiveMode(rawValue: defaults.string(forKey: "systemmonitor.liveMode") ?? "") ?? .off
        showProcesses = defaults.bool(forKey: "systemmonitor.showProcesses")
    }

    private func save(_ value: Any, _ key: String) {
        defaults.set(value, forKey: "systemmonitor." + key)
        onChange?()
    }
}

/// 잰 값과 최근 기록. 노치 화면을 보고 있을 때(또는 접힌 노치 옆 표시를 켰을 때)만 잰다.
@MainActor
@Observable
final class MonitorModel {
    let settings: MonitorSettings
    private(set) var cpu = History()
    private(set) var gpu = History()
    private(set) var memory = History()
    private(set) var networkIn = History()
    private(set) var networkOut = History()
    private(set) var cores: [Double] = []
    private(set) var memoryUsed: UInt64 = 0
    private(set) var memoryTotal: UInt64 = 0
    private(set) var memoryPressure = 1
    private(set) var swapUsed: UInt64 = 0
    private(set) var diskReadRate: Double = 0
    private(set) var diskWriteRate: Double = 0
    private(set) var diskFree: UInt64 = 0
    private(set) var diskTotal: UInt64 = 0
    private(set) var processes: [ProcessUsage] = []
    private(set) var hasGPU = true

    /// 잴 때마다 (접힌 노치 옆 표시 갱신)
    @ObservationIgnored var onSample: (() -> Void)?
    @ObservationIgnored private var last: RawSample?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var viewers = 0
    @ObservationIgnored private var liveNeeded = false
    @ObservationIgnored private let processSampler = ProcessSampler()
    @ObservationIgnored private var currentInterval: Double = 0
    #if DEBUG
    /// 스토어 그림: 예시 값을 고정하고 재지 않는다
    @ObservationIgnored private var debugFrozen = false
    #endif

    init(settings: MonitorSettings) {
        self.settings = settings
    }

    func panelAppeared() {
        viewers += 1
        reschedule()
        PluginEvent.post("systemmonitor.opened")
    }

    func panelDisappeared() {
        viewers = max(0, viewers - 1)
        reschedule()
    }

    func setLiveNeeded(_ needed: Bool) {
        liveNeeded = needed
        reschedule()
    }

    func stop() {
        viewers = 0
        liveNeeded = false
        reschedule()
    }

    /// 보는 사람이 있으면 설정 간격, 접힌 노치 옆 표시만 있으면 2초, 둘 다 없으면 멈춘다
    func reschedule() {
        #if DEBUG
        if debugFrozen { return }
        #endif
        let interval: Double = viewers > 0 ? settings.interval : (liveNeeded ? 2 : 0)
        guard interval != currentInterval else { return }
        currentInterval = interval
        timer?.invalidate()
        timer = nil
        guard interval > 0 else {
            last = nil
            processSampler.reset()
            return
        }
        tick()
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer.tolerance = interval * 0.2
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func tick() {
        let sample = Sampler.sample()
        memoryUsed = sample.memoryUsed
        memoryTotal = sample.memoryTotal
        memoryPressure = sample.memoryPressure
        swapUsed = sample.swapUsed
        diskFree = sample.diskFree
        diskTotal = sample.diskTotal
        hasGPU = sample.gpuUtilization != nil
        memory.append(sample.memoryTotal > 0 ? Double(sample.memoryUsed) / Double(sample.memoryTotal) : 0)
        if let last {
            let seconds = sample.time.timeIntervalSince(last.time)
            cpu.append(CPUTicks.usage(from: last.cpu, to: sample.cpu))
            cores = zip(last.cores, sample.cores).map { CPUTicks.usage(from: $0, to: $1) }
            gpu.append(sample.gpuUtilization ?? 0)
            networkIn.append(MonitorMath.rate(bytes: MonitorMath.counterDelta(old: last.networkIn, new: sample.networkIn), seconds: seconds))
            networkOut.append(MonitorMath.rate(bytes: MonitorMath.counterDelta(old: last.networkOut, new: sample.networkOut), seconds: seconds))
            diskReadRate = MonitorMath.rate(bytes: sample.diskRead >= last.diskRead ? sample.diskRead - last.diskRead : 0, seconds: seconds)
            diskWriteRate = MonitorMath.rate(bytes: sample.diskWrite >= last.diskWrite ? sample.diskWrite - last.diskWrite : 0, seconds: seconds)
        }
        last = sample
        if viewers > 0, settings.showProcesses {
            processes = processSampler.top(5)
        }
        onSample?()
    }

    #if DEBUG
    /// 스토어 그림용 예시 값
    func debugSample() {
        debugFrozen = true
        for index in 0..<60 {
            let wave = sin(Double(index) / 6)
            cpu.append(0.22 + 0.12 * wave + (index > 50 ? 0.15 : 0))
            gpu.append(0.08 + 0.05 * cos(Double(index) / 4))
            memory.append(0.58 + 0.02 * wave)
            networkIn.append(max(0, 900_000 + 700_000 * sin(Double(index) / 3)))
            networkOut.append(max(0, 90_000 + 60_000 * cos(Double(index) / 5)))
        }
        cores = [0.62, 0.48, 0.35, 0.22, 0.18, 0.12, 0.09, 0.05, 0.31, 0.27, 0.14, 0.08]
        memoryTotal = 24 * 1_073_741_824
        memoryUsed = UInt64(Double(memoryTotal) * 0.6)
        memoryPressure = 1
        swapUsed = 0
        diskFree = 412_000_000_000
        diskTotal = 994_000_000_000
        diskReadRate = 2_400_000
        diskWriteRate = 380_000
        processes = [
            ProcessUsage(id: 1, name: "Xcode", cpu: 0.84), ProcessUsage(id: 2, name: "Safari", cpu: 0.31),
            ProcessUsage(id: 3, name: "Music", cpu: 0.06), ProcessUsage(id: 4, name: "Magic Notch", cpu: 0.01),
        ]
    }
    #endif
}
