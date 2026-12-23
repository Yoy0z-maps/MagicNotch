import Foundation
import Observation

/// 메모 설정 (UserDefaults 키는 "memo."으로 시작)
@MainActor
@Observable
final class MemoSettings {
    /// ⌃⌥N으로 노치의 메모 화면 열기
    var hotKeyEnabled: Bool { didSet { defaults.set(hotKeyEnabled, forKey: "memo.hotKeyEnabled"); onChange?() } }
    /// 메모를 저장하면 노치를 닫는다
    var closeAfterSaving: Bool { didSet { defaults.set(closeAfterSaving, forKey: "memo.closeAfterSaving") } }

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["memo.hotKeyEnabled": true, "memo.closeAfterSaving": false])
        hotKeyEnabled = defaults.bool(forKey: "memo.hotKeyEnabled")
        closeAfterSaving = defaults.bool(forKey: "memo.closeAfterSaving")
    }
}
