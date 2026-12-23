import AVFoundation
import ConvertCore
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// 변환 옵션 (설정에서 한 번 읽어 넘긴다)
struct ConvertOptions: Sendable {
    var jpegQuality: Double = 0.85
    var maxImageSize: Int = 0
    var removeLocation = true
    var videoPreset = AVAssetExportPresetHighestQuality
    var gifFPS = 12
    var gifWidth = 640
    /// GIF로 만들 최대 길이 (초)
    var gifMaxSeconds: Double = 30
}

enum ConvertError: LocalizedError {
    case unreadable
    case cannotWrite
    case noVideoTrack
    case exportFailed(String)

    var errorDescription: String? {
        switch self {
        case .unreadable: L("파일을 읽지 못했습니다")
        case .cannotWrite: L("결과 파일을 쓰지 못했습니다")
        case .noVideoTrack: L("동영상이 들어 있지 않습니다")
        case .exportFailed(let reason): reason
        }
    }
}

/// 실제 변환 (메인 스레드 밖에서 돈다)
enum ConvertEngine {
    // MARK: 사진

    /// 사진 → JPG·PNG. 방향(회전)을 픽셀에 적용하고, 원하면 크기를 줄이고 위치 정보를 뺀다.
    static func convertImage(_ input: URL, to output: URL, target: ConvertTarget, options: ConvertOptions) throws {
        guard let source = CGImageSourceCreateWithURL(input as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else {
            throw ConvertError.unreadable
        }
        let width = properties[kCGImagePropertyPixelWidth] as? Int ?? 0
        let height = properties[kCGImagePropertyPixelHeight] as? Int ?? 0
        let size = ConvertFormats.scaledSize(CGSize(width: width, height: height), maxDimension: options.maxImageSize)
        // 썸네일 API로 그리면 방향이 픽셀에 적용되고 크기도 줄일 수 있다 (원본 크기도 같은 경로)
        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: max(1, Int(max(size.width, size.height))),
            kCGImageSourceShouldCacheImmediately: true,
        ]
        guard var image = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary) else {
            throw ConvertError.unreadable
        }
        if target == .jpg, image.alphaInfo.hasAlpha {
            image = flattened(image) ?? image
        }
        let type = target == .jpg ? UTType.jpeg : UTType.png
        guard let destination = CGImageDestinationCreateWithURL(output as CFURL, type.identifier as CFString, 1, nil) else {
            throw ConvertError.cannotWrite
        }
        // 촬영 정보는 남기고 방향은 이미 적용했으니 1로, 위치 정보는 설정에 따라 뺀다
        var metadata = properties
        for key in [kCGImagePropertyPixelWidth, kCGImagePropertyPixelHeight, kCGImagePropertyDepth,
                    kCGImagePropertyHasAlpha, kCGImagePropertyColorModel] {
            metadata[key] = nil
        }
        metadata[kCGImagePropertyOrientation] = 1
        if var tiff = metadata[kCGImagePropertyTIFFDictionary] as? [CFString: Any] {
            tiff[kCGImagePropertyTIFFOrientation] = 1
            metadata[kCGImagePropertyTIFFDictionary] = tiff
        }
        if options.removeLocation { metadata[kCGImagePropertyGPSDictionary] = nil }
        if target == .jpg { metadata[kCGImageDestinationLossyCompressionQuality] = options.jpegQuality }
        CGImageDestinationAddImage(destination, image, metadata as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw ConvertError.cannotWrite }
    }

    /// 투명한 부분을 흰색으로 채운다 (JPG는 투명을 지원하지 않는다)
    private static func flattened(_ image: CGImage) -> CGImage? {
        let space = image.colorSpace.flatMap { $0.model == .rgb ? $0 : nil } ?? CGColorSpace(name: CGColorSpace.sRGB)!
        guard let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        let rect = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(rect)
        context.draw(image, in: rect)
        return context.makeImage()
    }

    // MARK: 동영상

    /// 동영상 → H.264·AAC MP4
    static func convertVideoToMP4(_ input: URL, to output: URL, options: ConvertOptions,
                                  progress: @escaping @Sendable (Double) -> Void) async throws {
        let asset = AVURLAsset(url: input)
        guard try await !asset.loadTracks(withMediaType: .video).isEmpty else { throw ConvertError.noVideoTrack }
        guard let session = AVAssetExportSession(asset: asset, presetName: options.videoPreset) else {
            throw ConvertError.exportFailed(L("이 동영상은 MP4로 바꿀 수 없습니다"))
        }
        session.shouldOptimizeForNetworkUse = true
        let watcher = Task {
            for await state in session.states(updateInterval: 0.3) {
                if case .exporting(let exportProgress) = state { progress(exportProgress.fractionCompleted) }
            }
        }
        defer { watcher.cancel() }
        do {
            try await session.export(to: output, as: .mp4)
        } catch {
            try? FileManager.default.removeItem(at: output)
            throw ConvertError.exportFailed(error.localizedDescription)
        }
    }

    /// 동영상 → GIF (처음 `gifMaxSeconds`초까지, 정한 초당 프레임과 가로 크기로)
    static func convertVideoToGIF(_ input: URL, to output: URL, options: ConvertOptions,
                                  progress: @escaping @Sendable (Double) -> Void) async throws {
        let asset = AVURLAsset(url: input)
        guard try await !asset.loadTracks(withMediaType: .video).isEmpty else { throw ConvertError.noVideoTrack }
        let duration = try await asset.load(.duration).seconds
        let times = ConvertFormats.gifFrameTimes(duration: duration, fps: options.gifFPS, maxSeconds: options.gifMaxSeconds)
        guard !times.isEmpty else { throw ConvertError.unreadable }
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: options.gifWidth, height: options.gifWidth * 4)
        let tolerance = CMTime(seconds: 0.5 / Double(options.gifFPS), preferredTimescale: 600)
        generator.requestedTimeToleranceBefore = tolerance
        generator.requestedTimeToleranceAfter = tolerance

        guard let destination = CGImageDestinationCreateWithURL(output as CFURL, UTType.gif.identifier as CFString,
                                                                times.count, nil) else { throw ConvertError.cannotWrite }
        CGImageDestinationSetProperties(destination, [
            kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0],
        ] as CFDictionary)
        let frameProperties = [
            kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1.0 / Double(options.gifFPS)],
        ] as CFDictionary
        var done = 0
        for await result in generator.images(for: times.map { CMTime(seconds: $0, preferredTimescale: 600) }) {
            try Task.checkCancellation()
            if let image = try? result.image {
                CGImageDestinationAddImage(destination, image, frameProperties)
            }
            done += 1
            progress(Double(done) / Double(times.count))
        }
        guard CGImageDestinationFinalize(destination) else {
            try? FileManager.default.removeItem(at: output)
            throw ConvertError.cannotWrite
        }
    }
}

extension CGImageAlphaInfo {
    var hasAlpha: Bool {
        switch self {
        case .none, .noneSkipFirst, .noneSkipLast: false
        default: true
        }
    }
}
