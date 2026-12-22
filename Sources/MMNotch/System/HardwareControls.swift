import AppKit
import CoreGraphics

// MARK: - 내장 디스플레이 밝기

/// DisplayServices 비공개 프레임워크로 내장 디스플레이 밝기를 읽고 쓴다.
/// 함수가 없으면 nil/false를 돌려주므로 앱이 죽지 않는다.
enum DisplayBrightness {
    private typealias GetFunction = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias SetFunction = @convention(c) (CGDirectDisplayID, Float) -> Int32

    private nonisolated(unsafe) static let handle = dlopen(
        "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY
    )
    private static let getFunction: GetFunction? = handle
        .flatMap { dlsym($0, "DisplayServicesGetBrightness") }
        .map { unsafeBitCast($0, to: GetFunction.self) }
    private static let setFunction: SetFunction? = handle
        .flatMap { dlsym($0, "DisplayServicesSetBrightness") }
        .map { unsafeBitCast($0, to: SetFunction.self) }

    /// 내장 디스플레이 ID (클램쉘 모드 등으로 없으면 nil)
    static var builtInDisplayID: CGDirectDisplayID? {
        var count: UInt32 = 0
        CGGetOnlineDisplayList(0, nil, &count)
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        CGGetOnlineDisplayList(count, &ids, &count)
        return ids.first { CGDisplayIsBuiltin($0) != 0 }
    }

    static func get(_ display: CGDirectDisplayID) -> Float? {
        guard let getFunction else { return nil }
        var value: Float = 0
        return getFunction(display, &value) == 0 ? value : nil
    }

    @discardableResult
    static func set(_ display: CGDirectDisplayID, _ value: Float) -> Bool {
        guard let setFunction else { return false }
        return setFunction(display, min(max(value, 0), 1)) == 0
    }
}

// MARK: - 볼륨·밝기 키 가로채기

/// 볼륨·밝기 키(NX_SYSDEFINED 이벤트)를 가로채는 이벤트 탭.
/// 손쉬운 사용 권한이 있어야 만들어진다. 핸들러가 true를 돌려주면 시스템으로 보내지 않는다(= 시스템 HUD가 안 뜸).
final class MediaKeyTap {
    enum Key: Int {
        case soundUp = 0
        case soundDown = 1
        case brightnessUp = 2
        case brightnessDown = 3
        case mute = 7
        case play = 16
        case next = 17
        case previous = 18
    }

    struct Press {
        var key: Key
        var isDown: Bool
        var isRepeat: Bool
        var modifiers: NSEvent.ModifierFlags
    }

    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private let handler: (Press) -> Bool

    /// - Parameter handler: 메인 스레드에서 불린다. 빨리 끝나야 한다.
    init(handler: @escaping (Press) -> Bool) {
        self.handler = handler
    }

    var isRunning: Bool { tap != nil }

    /// 권한이 없으면 false
    func start() -> Bool {
        guard tap == nil else { return true }
        let mask = CGEventMask(1 << 14) // NX_SYSDEFINED
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: mediaKeyTapCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }
        self.tap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        tap = nil
        source = nil
    }

    fileprivate func process(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        guard type.rawValue == 14,
              let nsEvent = NSEvent(cgEvent: event),
              nsEvent.subtype.rawValue == 8 // NX_SUBTYPE_AUX_CONTROL_BUTTONS
        else { return Unmanaged.passUnretained(event) }

        let data1 = nsEvent.data1
        let keyCode = (data1 & 0xFFFF_0000) >> 16
        let keyFlags = data1 & 0x0000_FFFF
        guard let key = Key(rawValue: keyCode) else { return Unmanaged.passUnretained(event) }

        let press = Press(
            key: key,
            isDown: ((keyFlags & 0xFF00) >> 8) == 0xA,
            isRepeat: (keyFlags & 0x1) == 1,
            modifiers: nsEvent.modifierFlags.intersection(.deviceIndependentFlagsMask)
        )
        return handler(press) ? nil : Unmanaged.passUnretained(event)
    }

    deinit { stop() }
}

private func mediaKeyTapCallback(
    proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let userInfo else { return Unmanaged.passUnretained(event) }
    let tap = Unmanaged<MediaKeyTap>.fromOpaque(userInfo).takeUnretainedValue()
    return tap.process(type: type, event: event)
}
