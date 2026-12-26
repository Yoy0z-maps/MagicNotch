import CoreGraphics
import Foundation

/// 바꿀 형식
public enum ConvertTarget: String, CaseIterable, Codable, Sendable {
    /// 사진: 어디서나 열리는 JPG
    case jpg
    /// 사진: 투명한 부분을 지키는 PNG
    case png
    /// 동영상: H.264·AAC MP4 (Windows·Android·웹에서 재생)
    case mp4
    /// 동영상: 소리 없는 움직이는 그림
    case gif

    public var fileExtension: String { rawValue }

    public var kind: MediaKind {
        switch self {
        case .jpg, .png: .image
        case .mp4, .gif: .video
        }
    }
}

public enum MediaKind: Sendable {
    case image, video
}

public enum ConvertFormats {
    /// 한 번에 바꿀 수 있는 파일 수
    public static let batchLimit = 10

    /// 기다리거나 바꾸는 중인 파일이 `pending`개일 때 `count`개 가운데 더 받을 수 있는 수
    public static func accepted(_ count: Int, pending: Int) -> Int {
        min(count, max(0, batchLimit - pending))
    }

    /// macOS가 읽을 수 있는 사진 (HEIC, WebP, AVIF, JPEG XL, RAW 등)
    public static let imageExtensions: Set<String> = [
        "heic", "heif", "hif", "webp", "avif", "jxl", "png", "jpg", "jpeg", "jpe", "tif", "tiff", "bmp", "gif",
        "psd", "tga", "ico", "icns", "exr", "dng", "cr2", "cr3", "nef", "nrw", "arw", "raf", "orf", "rw2", "pef", "srw",
    ]
    /// macOS가 재생할 수 있는 동영상 (아이폰의 HEVC·ProRes MOV 포함)
    public static let videoExtensions: Set<String> = ["mov", "mp4", "m4v", "3gp", "3g2"]

    public static func kind(of url: URL) -> MediaKind? {
        let ext = url.pathExtension.lowercased()
        if imageExtensions.contains(ext) { return .image }
        if videoExtensions.contains(ext) { return .video }
        return nil
    }

    public static func targets(for kind: MediaKind) -> [ConvertTarget] {
        ConvertTarget.allCases.filter { $0.kind == kind }
    }

    /// 결과 파일 위치: 폴더 안 "이름.확장자". 이미 있으면 "이름 2.확장자", "이름 3.확장자" …
    public static func outputURL(for input: URL, target: ConvertTarget, in folder: URL,
                                 exists: (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path) }) -> URL {
        let base = input.deletingPathExtension().lastPathComponent
        var candidate = folder.appending(path: "\(base).\(target.fileExtension)")
        var number = 2
        while exists(candidate) || candidate.standardizedFileURL == input.standardizedFileURL {
            candidate = folder.appending(path: "\(base) \(number).\(target.fileExtension)")
            number += 1
        }
        return candidate
    }

    /// 긴 변이 `maxDimension`을 넘지 않게 줄인 크기 (키우지는 않는다. nil·0이면 그대로)
    public static func scaledSize(_ size: CGSize, maxDimension: Int?) -> CGSize {
        guard let maxDimension, maxDimension > 0 else { return size }
        let longest = max(size.width, size.height)
        guard longest > CGFloat(maxDimension) else { return size }
        let scale = CGFloat(maxDimension) / longest
        return CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
    }

    /// GIF 프레임 시각 (초). 너무 길면 `maxSeconds`까지만.
    public static func gifFrameTimes(duration: Double, fps: Int, maxSeconds: Double) -> [Double] {
        guard duration > 0, fps > 0 else { return [] }
        let length = min(duration, maxSeconds)
        let count = max(1, Int((length * Double(fps)).rounded(.down)))
        return (0..<count).map { Double($0) / Double(fps) }
    }
}
