import Foundation

/// 받아쓴 글을 입력칸에 이어 붙이는 규칙
public enum MemoText {
    /// 사이에 공백을 넣는다. 단, 비어 있거나 이미 공백으로 끝나거나, 한자·가나처럼 띄어 쓰지 않는 글자끼리는 붙인다.
    public static func appending(_ addition: String, to draft: String) -> String {
        let addition = addition.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !addition.isEmpty else { return draft }
        guard let last = draft.last else { return addition }
        if last.isWhitespace { return draft + addition }
        if let first = addition.first, isUnspaced(last), isUnspaced(first) { return draft + addition }
        return draft + " " + addition
    }

    /// 중국어·일본어 글자 (띄어 쓰지 않는다)
    static func isUnspaced(_ character: Character) -> Bool {
        character.unicodeScalars.contains { scalar in
            switch scalar.value {
            case 0x3040...0x30FF, 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xF900...0xFAFF, 0x3000...0x303F, 0xFF00...0xFFEF: true
            default: false
            }
        }
    }
}
