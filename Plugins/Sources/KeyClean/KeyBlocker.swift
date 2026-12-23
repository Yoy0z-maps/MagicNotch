import AppKit
import CoreGraphics

/// 키 입력 막기: 이벤트 탭으로 키보드·미디어 키·기능 키 이벤트를 모두 버린다.
/// 손쉬운 사용 권한이 있어야 만들 수 있다. 앱이 멈추면 macOS가 탭을 꺼서 키가 다시 동작한다.
@MainActor
final class KeyBlocker {
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    /// 막은 키 수 (화면에 보여 준다)
    private(set) var blockedCount = 0
    var onBlocked: (() -> Void)?

    var isActive: Bool { tap != nil }

    /// 막기 시작. 권한이 없어 탭을 못 만들면 false
    func start() -> Bool {
        guard tap == nil else { return true }
        // 키 누름·뗌·보조키, 그리고 미디어·밝기 키(NX_SYSDEFINED = 14)
        let types: [CGEventType] = [.keyDown, .keyUp, .flagsChanged]
        var mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }
        mask |= CGEventMask(1) << 14
        let context = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: mask,
            callback: { _, type, event, context in
                // 너무 오래 걸리거나 사용자 입력으로 탭이 꺼지면 다시 켠다
                if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                    if let context {
                        let blocker = Unmanaged<KeyBlocker>.fromOpaque(context).takeUnretainedValue()
                        MainActor.assumeIsolated { blocker.reenable() }
                    }
                    return Unmanaged.passUnretained(event)
                }
                if let context {
                    let blocker = Unmanaged<KeyBlocker>.fromOpaque(context).takeUnretainedValue()
                    if type == .keyDown || type.rawValue == 14 {
                        MainActor.assumeIsolated { blocker.countBlocked() }
                    }
                }
                return nil
            },
            userInfo: context) else { return false }
        let source = CFMachPortCreateRunLoopSource(nil, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        self.tap = tap
        self.source = source
        blockedCount = 0
        return true
    }

    func stop() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let tap { CFMachPortInvalidate(tap) }
        tap = nil
        source = nil
    }

    private func reenable() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
    }

    private func countBlocked() {
        blockedCount += 1
        onBlocked?()
    }
}
