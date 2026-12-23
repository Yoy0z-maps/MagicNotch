import AppKit
import BatteryCore
import IOKit.ps
import MagicNotchKit
import Observation

/// 배터리 상태와 알림. 전원 상태가 바뀔 때 macOS가 알려 주고, 온도는 1분마다(노치 화면을 볼 때는 5초마다) 읽는다.
@MainActor
@Observable
final class BatteryModel {
    let settings: BatterySettings
    private(set) var status: BatteryStatus?
    /// macOS 충전 한도 (%). 없으면 nil
    private(set) var chargeLimit: Int?
    /// macOS가 보여 주는 최대 용량 (%)
    private(set) var systemHealth: Int?

    var chargeState: ChargeState? {
        status.map { ChargeState.of($0, limit: chargeLimit) }
    }

    /// 알림 (배터리 상태 바뀔 때)
    @ObservationIgnored var onAlert: ((BatteryAlertState.Alert) -> Void)?
    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private var alerts = BatteryAlertState()
    @ObservationIgnored private var runLoopSource: CFRunLoopSource?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var viewers = 0
    @ObservationIgnored private var lastPluggedIn: Bool?
    @ObservationIgnored private var healthCheckedAt: Date?
    @ObservationIgnored private var currentInterval: TimeInterval = 0
    @ObservationIgnored private var running = false
    #if DEBUG
    /// 스토어 그림: 예시 값을 고정하고 실제 배터리를 읽지 않는다
    @ObservationIgnored private var debugFrozen = false
    #endif

    init(settings: BatterySettings) {
        self.settings = settings
    }

    func start() {
        guard !running else { return }
        running = true
        let context = Unmanaged.passUnretained(self).toOpaque()
        if let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let model = Unmanaged<BatteryModel>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { model.refresh() }
        }, context)?.takeRetainedValue() {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode)
            runLoopSource = source
        }
        refresh()
        refreshLimit()
        reschedule()
    }

    func stop() {
        running = false
        if let runLoopSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .defaultMode) }
        runLoopSource = nil
        timer?.invalidate()
        timer = nil
        currentInterval = 0
        viewers = 0
    }

    func panelAppeared() {
        #if DEBUG
        if debugFrozen { return }
        #endif
        viewers += 1
        refresh()
        refreshLimit()
        refreshHealthIfNeeded()
        reschedule()
        PluginEvent.post("battery.opened")
    }

    func panelDisappeared() {
        viewers = max(0, viewers - 1)
        reschedule()
    }

    func reschedule() {
        let interval: TimeInterval = !running ? 0 : viewers > 0 ? 5 : 60
        guard interval != currentInterval else { return }
        currentInterval = interval
        timer?.invalidate()
        timer = nil
        guard interval > 0 else { return }
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = interval * 0.25
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func refresh() {
        guard let new = BatteryReader.read() else {
            status = nil
            return
        }
        status = new
        // 전원을 꽂거나 뺄 때 충전 한도를 다시 읽는다 (설정에서 바꿨을 수 있다)
        if lastPluggedIn != new.isPluggedIn {
            lastPluggedIn = new.isPluggedIn
            refreshLimit()
        }
        let fired = alerts.evaluate(new,
                                    targetLevel: settings.targetLevel > 0 ? settings.targetLevel : nil,
                                    lowLevel: settings.lowLevel > 0 ? settings.lowLevel : nil,
                                    hotTemperature: settings.hotTemperature > 0 ? Double(settings.hotTemperature) : nil)
        for alert in fired { onAlert?(alert) }
        onChange?()
    }

    func refreshLimit() {
        Task {
            let limit = await BatteryReader.nativeChargeLimit()
            chargeLimit = (limit ?? 100) < 100 ? limit : nil
            onChange?()
        }
    }

    private func refreshHealthIfNeeded() {
        if let healthCheckedAt, Date().timeIntervalSince(healthCheckedAt) < 6 * 3600 { return }
        healthCheckedAt = Date()
        Task { systemHealth = await BatteryReader.systemMaximumCapacity() }
    }

    #if DEBUG
    func debugSample() {
        stop()
        debugFrozen = true
        status = BatteryStatus(level: 78, isCharging: true, isPluggedIn: true, minutesToFull: 24, cycleCount: 121,
                               designCycleCount: 1000, designCapacity: 6249, nominalCapacity: 5856, adapterWatts: 68,
                               adapterName: "70W USB-C Power Adapter", systemLoad: 8.2, batteryPower: 31.6, temperature: 31.4)
        chargeLimit = 85
        systemHealth = 96
    }
    #endif
}
