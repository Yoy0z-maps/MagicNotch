import Foundation
import ImageIO
import UniformTypeIdentifiers

/// 캡처 파일 이름 짓기
public enum CaptureFileNamer {
    /// 예: "Screenshot 2026-12-22 at 15.09.08.png"
    public static func fileName(prefix: String, date: Date, ext: String, timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let stamp = String(format: "%04d-%02d-%02d at %02d.%02d.%02d",
                           c.year ?? 0, c.month ?? 0, c.day ?? 0, c.hour ?? 0, c.minute ?? 0, c.second ?? 0)
        return "\(prefix) \(stamp).\(ext)"
    }

    /// 같은 이름이 있으면 " 2", " 3"을 붙인다
    public static func uniqueURL(in folder: URL, fileName: String, exists: (URL) -> Bool) -> URL {
        let base = (fileName as NSString).deletingPathExtension
        let ext = (fileName as NSString).pathExtension
        var candidate = folder.appending(path: fileName)
        var number = 2
        while exists(candidate) {
            candidate = folder.appending(path: "\(base) \(number).\(ext)")
            number += 1
        }
        return candidate
    }
}

/// 움직이는 GIF 쓰기
public enum GIFWriter {
    /// - Parameters:
    ///   - frames: 순서대로의 장면
    ///   - delay: 장면마다 보여 줄 시간(초)
    public static func write(frames: [CGImage], delay: Double, to url: URL) -> Bool {
        guard !frames.isEmpty,
              let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, frames.count, nil) else {
            return false
        }
        let fileProperties = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary
        CGImageDestinationSetProperties(destination, fileProperties)
        let frameProperties = [kCGImagePropertyGIFDictionary: [
            kCGImagePropertyGIFDelayTime: delay,
            kCGImagePropertyGIFUnclampedDelayTime: delay,
        ]] as CFDictionary
        for frame in frames {
            CGImageDestinationAddImage(destination, frame, frameProperties)
        }
        return CGImageDestinationFinalize(destination)
    }

    /// 장면을 하나씩 더하는 쓰기 (긴 녹화를 메모리에 다 담지 않도록)
    public final class Stream {
        private let destination: CGImageDestination
        private let frameProperties: CFDictionary
        public private(set) var count = 0

        public init?(url: URL, expectedFrames: Int, delay: Double) {
            guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString,
                                                                    max(1, expectedFrames), nil) else { return nil }
            self.destination = destination
            CGImageDestinationSetProperties(destination, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
            frameProperties = [kCGImagePropertyGIFDictionary: [
                kCGImagePropertyGIFDelayTime: delay,
                kCGImagePropertyGIFUnclampedDelayTime: delay,
            ]] as CFDictionary
        }

        public func add(_ frame: CGImage) {
            CGImageDestinationAddImage(destination, frame, frameProperties)
            count += 1
        }

        public func finish() -> Bool { count > 0 && CGImageDestinationFinalize(destination) }
    }
}
