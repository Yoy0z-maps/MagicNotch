import AppKit
import Carbon.HIToolbox

/// Carbon `RegisterEventHotKey` 기반 전역 단축키. 손쉬운 사용 권한이 필요 없다.
/// 앱과 플러그인이 같은 등록부를 쓰도록 플러그인 API에 둔다.
@MainActor
public final class HotKey {
    private static var handlers: [UInt32: () -> Void] = [:]
    private static var combos: [UInt32: KeyCombo] = [:]
    private static var eventHandlerInstalled = false
    private static var nextID: UInt32 = 1
    private static let signature: OSType = 0x4D47_4E54 // "MGNT"

    private var ref: EventHotKeyRef?
    private let id: UInt32
    /// 다른 앱이 이 조합을 독점으로 잡고 있었다 (`exclusive`로 등록했을 때만 알 수 있다).
    /// 이때도 공유로 등록해 두지만, 누르면 그 앱이 먼저 받을 수 있다. (Magic Notch 1.3.0부터)
    public private(set) var takenByAnotherApp = false

    /// - Parameters:
    ///   - keyCode: `kVK_*` 가상 키 코드
    ///   - modifiers: `cmdKey | shiftKey` 같은 Carbon 수정키 조합
    public init?(keyCode: Int, modifiers: Int, handler: @escaping () -> Void) {
        id = Self.nextID
        Self.nextID += 1
        guard let ref = Self.register(id: id, keyCode: keyCode, modifiers: modifiers, options: 0) else { return nil }
        self.ref = ref
        Self.handlers[id] = handler
        Self.combos[id] = KeyCombo(keyCode: keyCode, modifiers: modifiers)
    }

    /// 다른 앱이 이미 쓰는지 알아보며 등록한다 (Magic Notch 1.3.0부터).
    /// `exclusive`면 독점으로 등록해 보고, 다른 앱이 독점으로 잡고 있으면 `takenByAnotherApp`을 켠 뒤 공유로 등록한다.
    public init?(combo: KeyCombo, exclusive: Bool, handler: @escaping () -> Void) {
        id = Self.nextID
        Self.nextID += 1
        var status: OSStatus = noErr
        var ref = exclusive
            ? Self.register(id: id, keyCode: combo.keyCode, modifiers: combo.modifiers,
                            options: OptionBits(kEventHotKeyExclusive), status: &status)
            : nil
        if ref == nil {
            if exclusive, status == eventHotKeyExistsErr { takenByAnotherApp = true }
            ref = Self.register(id: id, keyCode: combo.keyCode, modifiers: combo.modifiers, options: 0)
        }
        guard let ref else { return nil }
        self.ref = ref
        Self.handlers[id] = handler
        Self.combos[id] = combo
    }

    /// 이 앱(앱과 플러그인)이 지금 등록해 둔 조합 (Magic Notch 1.3.0부터)
    public static var registeredCombos: [KeyCombo] { Array(combos.values) }

    deinit {
        if let ref { UnregisterEventHotKey(ref) }
        let id = id
        MainActor.assumeIsolated {
            _ = Self.handlers.removeValue(forKey: id)
            _ = Self.combos.removeValue(forKey: id)
        }
    }

    private static func register(id: UInt32, keyCode: Int, modifiers: Int, options: OptionBits) -> EventHotKeyRef? {
        var status: OSStatus = noErr
        return register(id: id, keyCode: keyCode, modifiers: modifiers, options: options, status: &status)
    }

    private static func register(id: UInt32, keyCode: Int, modifiers: Int, options: OptionBits,
                                 status: inout OSStatus) -> EventHotKeyRef? {
        installEventHandlerIfNeeded()
        var ref: EventHotKeyRef?
        status = RegisterEventHotKey(
            UInt32(keyCode), UInt32(modifiers), EventHotKeyID(signature: signature, id: id),
            GetApplicationEventTarget(), options, &ref
        )
        guard status == noErr else {
            if options == 0 {
                NSLog("Magic Notch: 단축키 등록 실패 (\(status)) — 다른 앱이 이미 쓰고 있을 수 있습니다")
            }
            return nil
        }
        return ref
    }

    private static func installEventHandlerIfNeeded() {
        guard !eventHandlerInstalled else { return }
        eventHandlerInstalled = true
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID
            )
            guard status == noErr, hotKeyID.signature == HotKey.signature else { return OSStatus(eventNotHandledErr) }
            let id = hotKeyID.id
            DispatchQueue.main.async {
                MainActor.assumeIsolated { HotKey.handlers[id]?() }
            }
            return noErr
        }, 1, &spec, nil, nil)
    }
}
