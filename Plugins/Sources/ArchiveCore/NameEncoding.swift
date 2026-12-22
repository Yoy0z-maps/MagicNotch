import Foundation

/// UTF-8 표시가 없는 zip(대부분 Windows 탐색기·반디집·알집)에서 파일 이름을 읽는 인코딩
public enum ZipNameEncoding: String, CaseIterable, Codable, Sendable {
    case utf8
    case korean        // CP949 (한국어 Windows)
    case japanese      // CP932 (Shift_JIS)
    case simplifiedChinese  // GB18030 (GBK 포함)
    case traditionalChinese // CP950 (Big5)
    case western       // CP437 (영어·서유럽 Windows 탐색기의 OEM 코드 페이지)

    var cfEncoding: CFStringEncodings? {
        switch self {
        case .utf8: nil
        case .korean: .dosKorean
        case .japanese: .dosJapanese
        case .simplifiedChinese: .GB_18030_2000
        case .traditionalChinese: .dosChineseTrad
        case .western: .dosLatinUS
        }
    }

    public var stringEncoding: String.Encoding {
        guard let cf = cfEncoding else { return .utf8 }
        return String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(cf.rawValue)))
    }

    /// bsdtar `--options hdrcharset=` 값 (macOS iconv 이름)
    public var iconvName: String {
        switch self {
        case .utf8: "UTF-8"
        case .korean: "CP949"
        case .japanese: "CP932"
        case .simplifiedChinese: "GB18030"
        case .traditionalChinese: "CP950"
        case .western: "CP437"
        }
    }

    public func decode(_ bytes: Data) -> String? {
        if self == .utf8 { return String(data: bytes, encoding: .utf8) }
        // CFString 변환은 잘못된 바이트를 만나면 nil을 돌려준다
        guard let string = String(data: bytes, encoding: stringEncoding) else { return nil }
        // 되돌려 인코딩했을 때 같은 바이트여야 제대로 읽은 것
        guard string.data(using: stringEncoding) == bytes else { return nil }
        return string
    }

    public func encode(_ string: String) -> Data? {
        string.data(using: stringEncoding, allowLossyConversion: false)
    }

    /// 사용자의 언어 순서로 먼저 해 볼 인코딩을 정한다
    public static func candidates(preferredLanguages: [String]) -> [ZipNameEncoding] {
        var order: [ZipNameEncoding] = []
        for language in preferredLanguages {
            let code = language.lowercased()
            let encoding: ZipNameEncoding? =
                code.hasPrefix("ko") ? .korean :
                code.hasPrefix("ja") ? .japanese :
                (code.hasPrefix("zh-hant") || code.hasPrefix("zh-tw") || code.hasPrefix("zh-hk")) ? .traditionalChinese :
                code.hasPrefix("zh") ? .simplifiedChinese : nil
            if let encoding, !order.contains(encoding) { order.append(encoding) }
        }
        for encoding in [ZipNameEncoding.korean, .japanese, .simplifiedChinese, .traditionalChinese, .western]
        where !order.contains(encoding) {
            order.append(encoding)
        }
        return order
    }

    /// 이름들이 이 인코딩으로 읽었을 때 얼마나 그럴듯한지. 읽을 수 없으면 nil.
    /// 글자마다 흔히 쓰는 글자면 +, 깨진 글에서 자주 보이는 글자(반각 가타카나, 드문 확장 영역, 상자 그리기 문자 등)면 −.
    public func plausibility(of names: [Data]) -> Double? {
        var score = 0.0
        var count = 0
        for bytes in names {
            guard let text = decode(bytes) else { return nil }
            for scalar in text.unicodeScalars where scalar.value >= 0x80 {
                count += 1
                score += weight(scalar)
            }
        }
        return count == 0 ? 0 : score / Double(count)
    }

    private func weight(_ s: Unicode.Scalar) -> Double {
        let v = s.value
        if v < 0x20 || (0x7F...0x9F).contains(v) || (0xE000...0xF8FF).contains(v) || v == 0xFFFD { return -4 }
        switch self {
        case .utf8:
            return 1
        case .korean:
            if (0xAC00...0xD7A3).contains(v) {
                // KS X 1001에 있는 흔한 한글(2,350자)인지: CP949로 다시 쓰면 첫 바이트가 0xB0–0xC8, 둘째가 0xA1 이상
                if let d = encode(String(s)), d.count == 2, (0xB0...0xC8).contains(d[d.startIndex]), d[d.startIndex + 1] >= 0xA1 { return 2 }
                return -1.5
            }
            if (0x4E00...0x9FFF).contains(v) { return 0.3 }   // 한자
            return symbolWeight(v)
        case .japanese:
            if (0x3040...0x30FF).contains(v) { return 2 }      // 히라가나·가타카나
            if (0xFF61...0xFF9F).contains(v) { return -1.5 }   // 반각 가타카나: 다른 인코딩을 잘못 읽을 때 흔함
            if (0x4E00...0x9FFF).contains(v) {
                // JIS 제1수준 한자(흔한 글자): Shift_JIS 첫 바이트 0x88–0x98
                if let d = encode(String(s)), d.count == 2, (0x88...0x98).contains(d[d.startIndex]) { return 1.2 }
                return 0.5
            }
            return symbolWeight(v)
        case .simplifiedChinese:
            if (0x4E00...0x9FFF).contains(v) {
                // GB2312 1·2급 한자(흔한 글자)인지: 첫 바이트 0xB0–0xF7, 둘째 0xA1 이상
                if let d = encode(String(s)), d.count == 2, (0xB0...0xF7).contains(d[d.startIndex]), d[d.startIndex + 1] >= 0xA1 { return 1.2 }
                return -1
            }
            return symbolWeight(v) - (v > 0xFFFF ? 2 : 0)
        case .traditionalChinese:
            if (0x4E00...0x9FFF).contains(v) {
                // Big5 상용자 영역: 첫 바이트 0xA4–0xC6
                if let d = encode(String(s)), d.count == 2, (0xA4...0xC6).contains(d[d.startIndex]) { return 1.1 }
                return -1
            }
            return symbolWeight(v)
        case .western:
            if (0x00C0...0x024F).contains(v) { return 1 }       // 악센트가 붙은 라틴 문자
            if (0x2500...0x259F).contains(v) || (0x0370...0x03FF).contains(v) || (0x2200...0x22FF).contains(v) { return -2 }
            return symbolWeight(v)
        }
    }

    private func symbolWeight(_ v: UInt32) -> Double {
        if (0x3000...0x303F).contains(v) || (0xFF01...0xFF5E).contains(v) || (0x2010...0x206F).contains(v) { return 0.5 }
        if (0x3131...0x318E).contains(v) { return -0.5 }        // 낱자모
        return -0.5
    }

    /// 가장 그럴듯한 인코딩을 고른다.
    /// - UTF-8 표시가 없는 이름 중 ASCII가 아닌 것만 본다. 없거나 모두 올바른 UTF-8이면 UTF-8.
    /// - 사용자의 언어 순서대로 해 보고, 충분히 그럴듯하면(평균 ≥ 1) 바로 고른다. 아니면 점수가 가장 높은 것.
    public static func detect(names: [Data], preferredLanguages: [String]) -> ZipNameEncoding {
        let nonASCII = names.filter { $0.contains { $0 >= 0x80 } }
        if nonASCII.isEmpty { return .utf8 }
        if nonASCII.allSatisfy({ String(data: $0, encoding: .utf8) != nil }) { return .utf8 }
        var best: (ZipNameEncoding, Double)?
        for encoding in candidates(preferredLanguages: preferredLanguages) {
            guard let score = encoding.plausibility(of: nonASCII) else { continue }
            if score >= 1 { return encoding }
            if best == nil || score > best!.1 { best = (encoding, score) }
        }
        return best?.0 ?? .western
    }
}

/// 이미 깨진 이름 고치기.
/// - Mac의 압축 해제 유틸리티·ditto는 UTF-8 표시가 없는 zip의 이름을 Mac Roman으로 읽어서 "∫∏∞Ìº≠"처럼 만든다.
///   (다른 도구는 CP437로 읽어 "║╕░φ"처럼 만들기도 한다.)
///   그 글자를 다시 그 인코딩의 바이트로 바꾸면 원래 바이트가 나오므로, 올바른 인코딩으로 다시 읽는다.
/// - 자모가 나뉜 한글(NFD)은 합친다(NFC).
public enum NameRepair {
    public static func repaired(_ name: String, preferredLanguages: [String]) -> String? {
        let misreadAs: [String.Encoding] = [.macOSRoman, ZipNameEncoding.western.stringEncoding]
        for wrong in misreadAs {
            guard let bytes = name.data(using: wrong, allowLossyConversion: false),
                  bytes.contains(where: { $0 >= 0x80 }) else { continue }
            let encoding = ZipNameEncoding.detect(names: [bytes], preferredLanguages: preferredLanguages)
            if encoding == .utf8, let fixed = String(data: bytes, encoding: .utf8) {
                return fixed.precomposedStringWithCanonicalMapping
            }
            if encoding != .western, let fixed = encoding.decode(bytes),
               (encoding.plausibility(of: [bytes]) ?? -1) >= 1 {
                return fixed.precomposedStringWithCanonicalMapping
            }
        }
        // Swift의 String ==는 NFC와 NFD를 같다고 보므로 유니코드 스칼라로 비교한다
        let composed = name.precomposedStringWithCanonicalMapping
        return composed.unicodeScalars.elementsEqual(name.unicodeScalars) ? nil : composed
    }
}
