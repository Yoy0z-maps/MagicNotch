import Foundation
import Observation

/// 메모 설정 (UserDefaults 키는 "memo."으로 시작)
@MainActor
@Observable
final class MemoSettings {
    /// 단축키(처음에는 ⌃⌥N, 설정 → 단축키에서 바꾼다)로 노치의 메모 화면 열기
    var hotKeyEnabled: Bool { didSet { defaults.set(hotKeyEnabled, forKey: "memo.hotKeyEnabled"); onChange?() } }
    /// 메모를 저장하면 노치를 닫는다
    var closeAfterSaving: Bool { didSet { defaults.set(closeAfterSaving, forKey: "memo.closeAfterSaving") } }
    /// 입력칸에 받아쓰기(마이크) 버튼을 보인다
    var dictationEnabled: Bool { didSet { defaults.set(dictationEnabled, forKey: "memo.dictationEnabled") } }
    /// 받아쓰기 언어 ("" = Mac 언어 설정 순서대로)
    var dictationLocale: String { didSet { defaults.set(dictationLocale, forKey: "memo.dictationLocale") } }

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["memo.hotKeyEnabled": true, "memo.closeAfterSaving": false,
                                     "memo.dictationEnabled": true, "memo.dictationLocale": ""])
        hotKeyEnabled = defaults.bool(forKey: "memo.hotKeyEnabled")
        closeAfterSaving = defaults.bool(forKey: "memo.closeAfterSaving")
        dictationEnabled = defaults.bool(forKey: "memo.dictationEnabled")
        dictationLocale = defaults.string(forKey: "memo.dictationLocale") ?? ""
    }
}
