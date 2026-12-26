import CoreGraphics
import Foundation
import Testing
@testable import ConvertCore

@Suite struct ConvertFormatsTests {
    @Test func kinds() {
        #expect(ConvertFormats.kind(of: URL(filePath: "/a/IMG_0001.HEIC")) == .image)
        #expect(ConvertFormats.kind(of: URL(filePath: "/a/clip.MOV")) == .video)
        #expect(ConvertFormats.kind(of: URL(filePath: "/a/doc.pdf")) == nil)
        #expect(ConvertFormats.targets(for: .image) == [.jpg, .png])
        #expect(ConvertFormats.targets(for: .video) == [.mp4, .gif])
    }

    @Test func batchLimit() {
        #expect(ConvertFormats.accepted(3, pending: 0) == 3)
        #expect(ConvertFormats.accepted(80, pending: 0) == 10)
        #expect(ConvertFormats.accepted(5, pending: 8) == 2)
        #expect(ConvertFormats.accepted(1, pending: 10) == 0)
    }

    @Test func outputNames() {
        let folder = URL(filePath: "/tmp/out", directoryHint: .isDirectory)
        let input = URL(filePath: "/tmp/in/IMG_0001.HEIC")
        #expect(ConvertFormats.outputURL(for: input, target: .jpg, in: folder, exists: { _ in false }).lastPathComponent == "IMG_0001.jpg")
        let taken: Set<String> = ["IMG_0001.jpg", "IMG_0001 2.jpg"]
        #expect(ConvertFormats.outputURL(for: input, target: .jpg, in: folder, exists: { taken.contains($0.lastPathComponent) }).lastPathComponent == "IMG_0001 3.jpg")
        // 같은 형식으로 같은 폴더에 바꾸면 원본을 덮지 않는다
        let jpg = URL(filePath: "/tmp/in/photo.jpg")
        #expect(ConvertFormats.outputURL(for: jpg, target: .jpg, in: URL(filePath: "/tmp/in", directoryHint: .isDirectory), exists: { _ in false }).lastPathComponent == "photo 2.jpg")
    }

    @Test func scaling() {
        #expect(ConvertFormats.scaledSize(CGSize(width: 4032, height: 3024), maxDimension: 2048) == CGSize(width: 2048, height: 1536))
        #expect(ConvertFormats.scaledSize(CGSize(width: 800, height: 600), maxDimension: 2048) == CGSize(width: 800, height: 600))
        #expect(ConvertFormats.scaledSize(CGSize(width: 800, height: 600), maxDimension: nil) == CGSize(width: 800, height: 600))
    }

    @Test func gifFrames() {
        #expect(ConvertFormats.gifFrameTimes(duration: 1, fps: 4, maxSeconds: 30) == [0, 0.25, 0.5, 0.75])
        #expect(ConvertFormats.gifFrameTimes(duration: 100, fps: 10, maxSeconds: 30).count == 300)
        #expect(ConvertFormats.gifFrameTimes(duration: 0, fps: 10, maxSeconds: 30).isEmpty)
    }
}
