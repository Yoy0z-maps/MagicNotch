import AppKit
import ApplicationServices
import Carbon.HIToolbox
import IOKit.ps
import Observation
import ServiceManagement

// MARK: - 붙여넣기 (⌘V 합성)

enum PasteSimulator {
    /// 손쉬운 사용 권한이 있어야 다른 앱에 ⌘V를 보낼 수 있다.
    static var isTrusted: Bool { AXIsProcessTrusted() }

    /// 시스템 권한 요청 창을 띄운다.
    static func requestTrust() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    /// 사용자가 권한을 달라고 눌렀을 때: macOS 요청 창을 띄우고, 창이 뜨지 않으면 시스템 설정의 손쉬운 사용을 연다.
    /// macOS는 이 요청 창을 앱마다 처음 한 번만 띄운다. 그 뒤로는 아무 일도 일어나지 않아서
    /// 사용자가 어디서 허용해야 하는지 알 수 없었다.
    @MainActor static func requestTrustOrOpenSettings() {
        guard !isTrusted else { return }
        // 연달아 눌러도 시스템 설정을 여러 번 열지 않는다
        if let last = lastRequest, Date().timeIntervalSince(last) < 2 { return }
        lastRequest = Date()
        requestTrust()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(900))
            if !isTrusted, !isPromptVisible { openAccessibilitySettings() }
        }
    }

    @MainActor private static var lastRequest: Date?

    /// macOS의 손쉬운 사용 요청 창이 화면에 떠 있는지 (창 주인 이름만 본다. 화면 기록 권한이 필요 없다)
    static var isPromptVisible: Bool {
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.contains { ($0[kCGWindowOwnerName as String] as? String)?.localizedCaseInsensitiveContains("universalAccessAuthWarn") == true }
    }

    static func sendCommandV() {
        let source = CGEventSource(stateID: .combinedSessionState)
        let keyCode = CGKeyCode(kVK_ANSI_V)
        let down = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true)
        let up = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }
}

// MARK: - 로그인 시 실행

enum LaunchAtLogin {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func set(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}

// MARK: - 배터리

@MainActor
@Observable
final class BatteryMonitor {
    private(set) var hasBattery = false
    private(set) var level: Int = 0
    private(set) var isCharging = false
    private(set) var isPluggedIn = false
    private(set) var minutesRemaining: Int?

    /// 전원 연결/분리 시 호출 (노치 피크 표시용)
    @ObservationIgnored var onPowerSourceChange: ((BatteryMonitor) -> Void)?
    @ObservationIgnored private var runLoopSource: CFRunLoopSource?

    func start() {
        refresh(notify: false)
        let context = Unmanaged.passUnretained(self).toOpaque()
        guard let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let monitor = Unmanaged<BatteryMonitor>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { monitor.refresh(notify: true) }
        }, context)?.takeRetainedValue() else { return }
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode)
    }

    func refresh(notify: Bool) {
        let wasPluggedIn = isPluggedIn
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
        else { return }

        for source in list {
            guard let desc = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  (desc[kIOPSTypeKey] as? String) == kIOPSInternalBatteryType
            else { continue }
            hasBattery = true
            let current = desc[kIOPSCurrentCapacityKey] as? Int ?? 0
            let maxCapacity = max(1, desc[kIOPSMaxCapacityKey] as? Int ?? 100)
            level = Int((Double(current) / Double(maxCapacity) * 100).rounded())
            isCharging = desc[kIOPSIsChargingKey] as? Bool ?? false
            isPluggedIn = (desc[kIOPSPowerSourceStateKey] as? String) == kIOPSACPowerValue
            let minutes = desc[isCharging ? kIOPSTimeToFullChargeKey : kIOPSTimeToEmptyKey] as? Int ?? -1
            minutesRemaining = minutes > 0 ? minutes : nil
        }

        if notify, hasBattery, wasPluggedIn != isPluggedIn {
            onPowerSourceChange?(self)
        }
    }

    var symbolName: String {
        if isCharging || isPluggedIn { return "battery.100percent.bolt" }
        switch level {
        case ..<13: return "battery.0percent"
        case ..<38: return "battery.25percent"
        case ..<63: return "battery.50percent"
        case ..<88: return "battery.75percent"
        default: return "battery.100percent"
        }
    }
}

// MARK: - 앱 아이콘 캐시

@MainActor
enum AppIconCache {
    private static var cache: [String: NSImage] = [:]

    static func icon(forBundleID bundleID: String?) -> NSImage? {
        guard let bundleID else { return nil }
        if let cached = cache[bundleID] { return cached }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        cache[bundleID] = icon
        return icon
    }
}
