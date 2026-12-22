import Foundation

/// 풀 수 있는 형식
enum ArchiveKind: Equatable {
    /// bsdtar로 푸는 묶음 (zip, 7z, rar, tar …)
    case archive(isZip: Bool)
    /// 파일 하나만 압축한 것
    case gzip, bzip2, xz

    /// 파일 이름으로 판단 (".tar.gz"처럼 두 단계인 것은 묶음)
    init?(url: URL) {
        let name = url.lastPathComponent.lowercased()
        let ext = url.pathExtension.lowercased()
        let stem = (name as NSString).deletingPathExtension
        let innerTar = stem.hasSuffix(".tar")
        switch ext {
        case "zip": self = .archive(isZip: true)
        case "7z", "rar", "tar", "tgz", "tbz", "tbz2", "txz", "tlz", "iso", "cab", "lzh", "lha", "cpio", "xar", "pkg", "ar", "deb", "cbz", "cbr":
            self = .archive(isZip: ext == "cbz")
        case "gz", "gzip": self = innerTar ? .archive(isZip: false) : .gzip
        case "bz2", "bzip2": self = innerTar ? .archive(isZip: false) : .bzip2
        case "xz", "lzma": self = innerTar ? .archive(isZip: false) : .xz
        default: return nil
        }
    }

    /// 앱이 "다음으로 열기"로 넘겨줄 확장자
    static let openableExtensions: Set<String> = [
        "zip", "7z", "rar", "tar", "tgz", "tbz", "tbz2", "txz", "gz", "gzip", "bz2", "bzip2", "xz", "lzma",
        "iso", "cab", "lzh", "lha", "cpio", "xar", "cbz", "cbr",
    ]

    /// 압축을 풀면 생길 이름의 기본값 ("보고서.tar.gz" → "보고서")
    static func baseName(of url: URL) -> String {
        var name = url.lastPathComponent
        for _ in 0..<2 {
            let ext = (name as NSString).pathExtension.lowercased()
            guard !ext.isEmpty, openableExtensions.contains(ext) || ext == "tar" else { break }
            name = (name as NSString).deletingPathExtension
        }
        return name.isEmpty ? url.lastPathComponent : name
    }
}

enum FileNames {
    /// 폴더 안에서 겹치지 않는 이름 ("이름 (2).zip")
    static func unique(_ name: String, in folder: URL) -> URL {
        var candidate = folder.appending(path: name)
        let ext = (name as NSString).pathExtension
        let stem = (name as NSString).deletingPathExtension
        var n = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            let numbered = ext.isEmpty ? "\(name) (\(n))" : "\(stem) (\(n)).\(ext)"
            candidate = folder.appending(path: numbered)
            n += 1
        }
        return candidate
    }
}
