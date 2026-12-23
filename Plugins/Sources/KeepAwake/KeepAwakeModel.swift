import AppKit
import IOKit.ps
import IOKit.pwr_mgt
import KeepAwakeCore
import Observation

/// 잠자기 방지 상태: 직접 켠 시간, 앱 조건, 배터리를 보고 전원 관리 assertion을 걸고 푼다
@MainActor
@Observable
final class KeepAwakeModel {
    let settings: KeepAwakeSettings
    private(set) var manualActive = false
    private(set) var manualStart: Date?
    private(set) var manualUntil: Date?
    /// 직접 켤 때 고른 시간 (분, 0은 끌 때까지)
    private(set) var manualMinutes: Int?
    /// 지금 깨어 있는 이유 (nil이면 잠들어도 됨)
    private(set) var reason: KeepAwakeReason?

    /// 이유가 바뀔 때 (노치 옆 표시·메뉴 갱신)
    @ObservationIgnored var onReasonChange: (() -> Void)?
    /// 배터리가 정한 값 이하로 내려가 직접 켠 것을 풀었을 때
    @ObservationIgnored var onBatteryRelease: ((Int) -> Void)?
    @ObservationIgnored private let assertion = PowerAssertion()
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var powerSource: CFRunLoopSource?
    @ObservationIgnored private var expiryTimer: Timer?
    @ObservationIgnored private var running = false

    init(settings: KeepAwakeSettings) {
        self.settings = settings
    }

    var isActive: Bool { reason != nil }

    func start() {
        guard !running else { return }
        running = true
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
                     NSWorkspace.didActivateApplicationNotification, NSWorkspace.didWakeNotification] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.evaluate() }
            })
        }
        // 전원 연결·배터리 잔량이 바뀔 때
        let context = Unmanaged.passUnretained(self).toOpaque()
        if let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let model = Unmanaged<KeepAwakeModel>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { model.evaluate() }
        }, context)?.takeRetainedValue() {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode)
            powerSource = source
        }
        evaluate()
    }

    func stop() {
        running = false
        for observer in observers { NSWorkspace.shared.notificationCenter.removeObserver(observer) }
        observers = []
        if let powerSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), powerSource, .defaultMode) }
        powerSource = nil
        expiryTimer?.invalidate()
        expiryTimer = nil
        clearManual()
        assertion.release()
        if reason != nil {
            reason = nil
            onReasonChange?()
        }
    }

    /// 직접 켜기 (분이 0이면 끌 때까지). 켜져 있으면 시간만 바꾼다.
    func turnOn(minutes: Int) {
        let now = Date()
        manualActive = true
        manualStart = now
        manualUntil = KeepAwakeRules.until(minutes: minutes, from: now)
        manualMinutes = minutes
        scheduleExpiry()
        evaluate()
    }

    func turnOff() {
        clearManual()
        evaluate()
    }

    /// 노치의 큰 버튼: 꺼져 있으면 기본 시간으로 켜고, 직접 켠 상태면 끈다
    func toggle() {
        if manualActive { turnOff() } else { turnOn(minutes: settings.defaultMinutes) }
    }

    func evaluate() {
        guard running else { return }
        var state = currentState()
        if state.manualExpired {
            clearManual()
            state = currentState()
        }
        if state.batteryTooLow, manualActive {
            clearManual()
            onBatteryRelease?(state.batteryLevel ?? 0)
            state = currentState()
        }
        let new = KeepAwakeRules.reason(for: state)
        assertion.set(active: new != nil, allowDisplaySleep: settings.allowDisplaySleep)
        if new != reason {
            reason = new
            onReasonChange?()
        }
    }

    private func currentState() -> KeepAwakeState {
        let power = PowerInfo.current()
        let workspace = NSWorkspace.shared
        return KeepAwakeState(
            now: Date(), manualActive: manualActive, manualUntil: manualUntil,
            triggers: settings.triggers, triggersEnabled: settings.triggersEnabled,
            triggersNeedPower: settings.triggersNeedPower,
            runningBundleIDs: Set(workspace.runningApplications.compactMap(\.bundleIdentifier)),
            frontmostBundleID: workspace.frontmostApplication?.bundleIdentifier,
            onBattery: power.onBattery, batteryLevel: power.level, batteryFloor: settings.batteryFloor)
    }

    private func clearManual() {
        manualActive = false
        manualStart = nil
        manualUntil = nil
        manualMinutes = nil
        expiryTimer?.invalidate()
        expiryTimer = nil
    }

    private func scheduleExpiry() {
        expiryTimer?.invalidate()
        expiryTimer = nil
        guard let manualUntil else { return }
        let timer = Timer(fire: manualUntil.addingTimeInterval(0.2), interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.evaluate() }
        }
        RunLoop.main.add(timer, forMode: .common)
        expiryTimer = timer
    }

    #if DEBUG
    /// 스토어 그림용: assertion을 걸지 않고 상태만 꾸민다
    func debugSet(reason: KeepAwakeReason?, start: Date?, until: Date?, minutes: Int?) {
        self.reason = reason
        manualMinutes = minutes
        manualActive = { if case .manual = reason { return true } else { return false } }()
        manualStart = start
        manualUntil = until
    }
    #endif
}

/// 전원 관리 assertion (pmset -g assertions에 "Magic Notch Keep Awake"로 보인다)
@MainActor
final class PowerAssertion {
    private var id: IOPMAssertionID = 0
    private var keepsDisplay = false

    func set(active: Bool, allowDisplaySleep: Bool) {
        guard active else { release(); return }
        if id != 0, keepsDisplay == !allowDisplaySleep { return }
        release()
        let type = allowDisplaySleep ? kIOPMAssertionTypePreventUserIdleSystemSleep : kIOPMAssertionTypePreventUserIdleDisplaySleep
        var newID: IOPMAssertionID = 0
        if IOPMAssertionCreateWithName(type as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn),
                                       "Magic Notch Keep Awake" as CFString, &newID) == kIOReturnSuccess {
            id = newID
            keepsDisplay = !allowDisplaySleep
        }
    }

    func release() {
        guard id != 0 else { return }
        IOPMAssertionRelease(id)
        id = 0
    }
}

/// 전원 상태 (배터리로 쓰는 중인지, 잔량)
enum PowerInfo {
    static func current() -> (onBattery: Bool, level: Int?) {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else { return (false, nil) }
        let providing = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?
        let onBattery = providing == kIOPSBatteryPowerValue
        var level: Int?
        let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] ?? []
        for source in list {
            guard let description = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  description[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let current = description[kIOPSCurrentCapacityKey] as? Int,
                  let max = description[kIOPSMaxCapacityKey] as? Int, max > 0 else { continue }
            level = current * 100 / max
        }
        return (onBattery, level)
    }
}
