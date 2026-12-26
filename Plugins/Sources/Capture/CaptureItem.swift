import AppKit
import CaptureCore
import ImageIO
import Observation
import UniformTypeIdentifiers

/// 캡처 하나 (이미지 또는 녹화 파일)
@MainActor
@Observable
final class CaptureItem: Identifiable {
    enum Kind { case image, video }

    let id = UUID()
    let kind: Kind
    /// 이미지 캡처의 원본 (편집하면 바뀐다)
    var image: CGImage?
    /// 점 → 픽셀 배율
    var scale: CGFloat
    /// 저장한 파일, 아직 저장하지 않았으면 임시 파일
    var fileURL: URL
    var isSaved: Bool
    var thumbnail: NSImage
    let date = Date()

    init(image: CGImage, scale: CGFloat, fileURL: URL, isSaved: Bool) {
        kind = .image
        self.image = image
        self.scale = scale
        self.fileURL = fileURL
        self.isSaved = isSaved
        thumbnail = NSImage(cgImage: image, size: NSSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale))
    }

    init(videoURL: URL, thumbnail: NSImage, isSaved: Bool) {
        kind = .video
        scale = 1
        fileURL = videoURL
        self.isSaved = isSaved
        self.thumbnail = thumbnail
    }

    var pointSize: NSSize {
        guard let image else { return thumbnail.size }
        return NSSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale)
    }

    var nsImage: NSImage? {
        guard let image else { return nil }
        return NSImage(cgImage: image, size: pointSize)
    }

    var isGIF: Bool { fileURL.pathExtension.lowercased() == "gif" }
}

/// PNG·JPEG로 바꾸기 (Retina 이미지가 제 크기로 열리도록 DPI를 넣는다)
enum ImageEncoder {
    static func data(_ image: CGImage, scale: CGFloat, format: CaptureSettings.ImageFormat) -> Data? {
        let data = NSMutableData()
        let type: UTType = format == .png ? .png : .jpeg
        guard let destination = CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil) else { return nil }
        var properties: [CFString: Any] = [
            kCGImagePropertyDPIWidth: 72 * scale,
            kCGImagePropertyDPIHeight: 72 * scale,
        ]
        if format == .jpeg { properties[kCGImageDestinationLossyCompressionQuality] = 0.9 }
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }
}

/// 클립보드에 쓰기
enum CapturePasteboard {
    @MainActor
    static func copy(image: CGImage, scale: CGFloat) {
        let size = NSSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects([NSImage(cgImage: image, size: size)])
        if let png = ImageEncoder.data(image, scale: scale, format: .png) {
            pasteboard.setData(png, forType: .png)
        }
    }

    @MainActor
    static func copy(file url: URL) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects([url as NSURL])
    }

    @MainActor
    static func copy(text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}

/// 캡처 파일을 둘 곳
@MainActor
enum CaptureFiles {
    /// 아직 저장하지 않은 캡처 (끌어 놓기·파일 트레이용). 앱을 켤 때마다 비운다.
    static let temporaryFolder: URL = {
        let url = FileManager.default.temporaryDirectory.appending(path: "MagicNotchCapture", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    /// 녹화하는 동안 쓰는 파일. 저장하거나 미리보기로 넘기면 비므로, 남아 있으면 마치지 못한 녹화다.
    static let recordingFolder: URL = {
        let url = FileManager.default.temporaryDirectory.appending(path: "MagicNotchCaptureRecording", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    static func unfinishedRecordings() -> [URL] {
        (try? FileManager.default.contentsOfDirectory(at: recordingFolder, includingPropertiesForKeys: nil))?
            .filter { $0.pathExtension == "mp4" } ?? []
    }

    /// 저장 폴더로 옮긴다. 옮기지 못하면 그 자리에 두어 다음에 다시 해 본다.
    @discardableResult
    static func save(_ url: URL, to folder: URL) -> Bool {
        do {
            try prepare(folder: folder)
            try FileManager.default.moveItem(at: url, to: uniqueURL(in: folder, name: url.lastPathComponent))
            return true
        } catch {
            return false
        }
    }

    static func clearTemporary() {
        let fm = FileManager.default
        for url in (try? fm.contentsOfDirectory(at: temporaryFolder, includingPropertiesForKeys: nil)) ?? [] {
            try? fm.removeItem(at: url)
        }
    }

    static func screenshotName(ext: String) -> String {
        CaptureFileNamer.fileName(prefix: L("스크린샷"), date: Date(), ext: ext)
    }

    static func recordingName(ext: String) -> String {
        CaptureFileNamer.fileName(prefix: L("화면 녹화"), date: Date(), ext: ext)
    }

    /// 폴더 안에서 겹치지 않는 이름
    static func uniqueURL(in folder: URL, name: String) -> URL {
        CaptureFileNamer.uniqueURL(in: folder, fileName: name) { FileManager.default.fileExists(atPath: $0.path) }
    }

    /// 저장 폴더를 만들고 쓸 수 있는지 확인한다
    static func prepare(folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }
}

