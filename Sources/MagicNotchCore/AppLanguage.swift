import Foundation

/// 앱 화면 언어. macOS의 앱별 언어(앱 설정의 `AppleLanguages`)를 그대로 쓰므로 시스템 설정 → 언어 및 지역 →
/// 응용 프로그램과 같은 값이고, 플러그인과 업데이트 창도 함께 바뀐다. 다시 시작해야 적용된다.
public enum AppLanguage {
    public static let defaultsKey = "AppleLanguages"

    /// 지원하는 언어 (Localizable.xcstrings와 같은 10개)와 그 언어로 쓴 이름.
    /// 맨 앞이 영어여야 한다: 맞는 언어가 없으면 앱처럼 영어로 고른다.
    public static let all: [(code: String, name: String)] = [
        ("en", "English"), ("ko", "한국어"), ("ja", "日本語"), ("zh-Hans", "简体中文"), ("zh-Hant", "繁體中文"),
        ("es", "Español"), ("fr", "Français"), ("de", "Deutsch"), ("pt-BR", "Português (Brasil)"), ("ru", "Русский"),
    ]

    /// 앱에 저장된 언어 순서에서 고른 언어. 저장된 값이 없으면 nil(Mac 설정을 따름).
    public static func choice(stored: [String]?) -> String? {
        guard let first = stored?.first else { return nil }
        return all.first { matches(first, $0.code) }?.code
    }

    /// 저장할 언어 순서. 고른 언어를 맨 앞에 두고 Mac의 언어 순서를 뒤에 남긴다
    /// (OCR·압축 파일 이름 판별이 `Locale.preferredLanguages`로 사용자가 쓰는 언어를 본다).
    public static func order(choosing code: String, system: [String]) -> [String] {
        let first = system.first { matches($0, code) } ?? code
        return [first] + system.filter { $0 != first }
    }

    /// 이 언어 순서로 실행하면 보일 언어
    public static func resolved(_ order: [String]) -> String {
        Bundle.preferredLocalizations(from: all.map(\.code), forPreferences: order).first ?? "en"
    }

    /// "ko-KR"은 ko, "zh-Hant-TW"는 zh-Hant
    private static func matches(_ identifier: String, _ code: String) -> Bool {
        identifier == code || identifier.hasPrefix(code + "-")
    }
}
