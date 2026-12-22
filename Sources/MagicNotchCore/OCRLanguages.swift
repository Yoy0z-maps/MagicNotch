import Foundation

/// 이미지 속 글자 인식(OCR)에 넘길 언어 목록.
/// 앱 화면과 같은 10개 언어를 쓰고, Mac의 언어 설정에 있는 언어를 앞에 둔다
/// (Vision은 목록 앞쪽 언어를 우선해서, 비슷하게 생긴 글자를 그 언어로 읽는다).
public enum OCRLanguages {
    /// Vision의 인식 언어 이름. 앱 화면 언어(Localizable.xcstrings)와 같은 10개.
    public static let all = ["en-US", "ko-KR", "ja-JP", "zh-Hans", "zh-Hant",
                             "es-ES", "fr-FR", "de-DE", "pt-BR", "ru-RU"]

    /// - Parameters:
    ///   - preferred: Mac의 언어 순서 (`Locale.preferredLanguages`, 예: "ko-KR", "zh-Hant-TW", "en-KR")
    ///   - available: Vision이 실제로 지원하는 언어. nil이면 거르지 않는다.
    public static func ordered(preferred: [String], available: [String]? = nil) -> [String] {
        var result: [String] = []
        for id in preferred {
            if let match = all.first(where: { matches($0, id) }), !result.contains(match) {
                result.append(match)
            }
        }
        result += all.filter { !result.contains($0) }
        if let available {
            result = result.filter(available.contains)
        }
        return result
    }

    /// "zh-Hant-TW"는 zh-Hant, "zh-TW"·"zh-HK"는 번체, "zh"·"zh-CN"은 간체, "pt-PT"도 pt-BR로 본다.
    static func matches(_ ocr: String, _ preferred: String) -> Bool {
        let locale = Locale(identifier: preferred)
        guard let language = locale.language.languageCode?.identifier else { return false }
        if language == "zh" {
            let script = locale.language.script?.identifier
                ?? (["TW", "HK", "MO"].contains(locale.region?.identifier ?? "") ? "Hant" : "Hans")
            return ocr == "zh-\(script)"
        }
        return ocr.hasPrefix(language + "-")
    }
}
