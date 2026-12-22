import AppKit
import AVFoundation
import CaptureCore

/// 녹화 파일 다루기: 첫 장면, GIF로 바꾸기, 잘라 내기
enum VideoTools {
    static func thumbnail(for url: URL) async -> NSImage? {
        if url.pathExtension.lowercased() == "gif" { return NSImage(contentsOf: url) }
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 800, height: 800)
        guard let (image, _) = try? await generator.image(at: CMTime(seconds: 0.1, preferredTimescale: 600)) else { return nil }
        return NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
    }

    /// 녹화를 움직이는 GIF로 바꾼다
    static func makeGIF(from source: URL, to target: URL, fps: Int, maxWidth: CGFloat) async -> Bool {
        let asset = AVURLAsset(url: source)
        guard let duration = try? await asset.load(.duration), duration.seconds > 0 else { return false }
        let fps = max(1, min(fps, 30))
        let step = 1.0 / Double(fps)
        let times = stride(from: 0.0, to: duration.seconds, by: step).map { CMTime(seconds: $0, preferredTimescale: 600) }
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: maxWidth, height: maxWidth * 4)
        let tolerance = CMTime(seconds: step / 2, preferredTimescale: 600)
        generator.requestedTimeToleranceBefore = tolerance
        generator.requestedTimeToleranceAfter = tolerance
        guard let writer = GIFWriter.Stream(url: target, expectedFrames: times.count, delay: step) else { return false }
        for await result in generator.images(for: times) {
            if let image = try? result.image { writer.add(image) }
        }
        return writer.finish()
    }

    /// `range` 구간만 남긴다 (다시 인코딩하지 않는다)
    static func trim(_ source: URL, range: CMTimeRange, to target: URL) async -> Bool {
        let asset = AVURLAsset(url: source)
        guard let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetPassthrough) else { return false }
        session.timeRange = range
        do {
            try await session.export(to: target, as: .mp4)
            return true
        } catch {
            return false
        }
    }
}
