import Foundation

/// Mac에서만 쓰는 파일 (압축할 때 빼고, 압축을 풀 때도 버린다)
public enum ArchiveJunk {
    private static let names: Set<String> = [
        ".DS_Store", "__MACOSX", ".Spotlight-V100", ".Trashes", ".fseventsd", ".TemporaryItems",
        ".DocumentRevisions-V100", ".VolumeIcon.icns", "Icon\r", ".localized",
    ]

    /// 경로 조각 하나가 Mac 전용 파일인지
    public static func isJunk(component: String) -> Bool {
        names.contains(component) || component.hasPrefix("._")
    }

    /// "a/__MACOSX/b" 같은 경로 전체
    public static func isJunk(path: String) -> Bool {
        path.split(separator: "/").contains { isJunk(component: String($0)) }
    }
}

/// Windows에서 문제 없는 파일 이름 만들기
public enum WindowsFileName {
    private static let invalid: Set<Character> = ["<", ">", ":", "\"", "/", "\\", "|", "?", "*"]
    private static let reserved: Set<String> = {
        var names: Set<String> = ["CON", "PRN", "AUX", "NUL"]
        for n in 1...9 { names.insert("COM\(n)"); names.insert("LPT\(n)") }
        return names
    }()

    /// 한글 자모가 나뉜 이름(NFD, Mac 기본)을 합친다(NFC). Windows·웹에서 "ㅎㅏㄴㄱㅡㄹ"처럼 보이는 문제를 막는다.
    public static func composed(_ name: String) -> String {
        name.precomposedStringWithCanonicalMapping
    }

    /// 이름 한 조각을 Windows에서 쓸 수 있게 바꾼다.
    /// - 쓸 수 없는 글자(< > : " / \ | ? * 와 제어 문자) → "_"
    /// - 끝의 마침표·공백 제거, 예약된 이름(CON, NUL, COM1 …) → 뒤에 "_"
    public static func sanitized(_ component: String) -> String {
        var result = String(component.map { ch -> Character in
            if invalid.contains(ch) { return "_" }
            if ch.unicodeScalars.contains(where: { $0.value < 0x20 }) { return "_" }
            return ch
        })
        while let last = result.last, last == "." || last == " " { result.removeLast() }
        if result.isEmpty { return "_" }
        let base = result.split(separator: ".", maxSplits: 1).first.map(String.init) ?? result
        if reserved.contains(base.uppercased().trimmingCharacters(in: .whitespaces)) {
            if let dot = result.firstIndex(of: ".") {
                result.insert("_", at: dot)
            } else {
                result += "_"
            }
        }
        return result
    }
}

/// 같은 폴더 안에서 이름이 겹치면 "이름 (2).확장자"로 바꾼다
public struct UniqueNamer {
    private var used: [String: Set<String>] = [:]   // 폴더 경로 → 쓴 이름(소문자: Windows는 대소문자 구분 없음)

    public init() {}

    public mutating func unique(_ name: String, in folder: String) -> String {
        var taken = used[folder, default: []]
        var candidate = name
        var n = 2
        while taken.contains(candidate.lowercased()) {
            let ext = (name as NSString).pathExtension
            let stem = (name as NSString).deletingPathExtension
            candidate = ext.isEmpty || stem.isEmpty ? "\(name) (\(n))" : "\(stem) (\(n)).\(ext)"
            n += 1
        }
        taken.insert(candidate.lowercased())
        used[folder] = taken
        return candidate
    }
}
