import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import CaptureCore

/// 행마다 다른 색을 칠한 긴 "페이지"
private func page(width: Int, height: Int) -> RGBAImage {
    var pixels = [UInt8](repeating: 255, count: width * height * 4)
    for y in 0..<height {
        // 행마다 겹치지 않는 값 (다음 행과 구분되도록 큰 소수로 섞는다)
        let value = UInt32(truncatingIfNeeded: (y &* 2_654_435_761) >> 8)
        for x in 0..<width {
            let i = (y * width + x) * 4
            pixels[i] = UInt8(truncatingIfNeeded: value) | 0x07
            pixels[i + 1] = UInt8(truncatingIfNeeded: value >> 8) | 0x07
            pixels[i + 2] = UInt8(truncatingIfNeeded: value >> 16) | 0x07
            pixels[i + 3] = 255
        }
    }
    return RGBAImage(width: width, height: height, pixels: pixels)
}

/// 페이지의 [offset, offset+h) 구간을 화면처럼 잘라 낸다. 머리글·바닥글은 고정된 색.
private func viewport(of page: RGBAImage, offset: Int, height: Int, header: Int = 0, footer: Int = 0) -> RGBAImage {
    let w = page.width
    var pixels = [UInt8]()
    pixels.reserveCapacity(w * height * 4)
    for row in 0..<height {
        if row < header {
            pixels.append(contentsOf: [UInt8](repeating: 10, count: w * 4))
        } else if row >= height - footer {
            pixels.append(contentsOf: [UInt8](repeating: 200, count: w * 4))
        } else {
            let source = offset + row
            pixels.append(contentsOf: page.pixels[(source * w * 4)..<((source + 1) * w * 4)])
        }
    }
    return RGBAImage(width: w, height: height, pixels: pixels)
}

@Suite struct ScrollStitcherTests {
    @Test func stitchesPlainScrolling() {
        let long = page(width: 64, height: 1000)
        let stitcher = ScrollStitcher()
        #expect(stitcher.add(viewport(of: long, offset: 0, height: 300)) == .first)
        #expect(stitcher.add(viewport(of: long, offset: 120, height: 300)) == .appended(rows: 120))
        #expect(stitcher.add(viewport(of: long, offset: 120, height: 300)) == .unchanged)
        #expect(stitcher.add(viewport(of: long, offset: 300, height: 300)) == .appended(rows: 180))
        #expect(stitcher.add(viewport(of: long, offset: 500, height: 300)) == .appended(rows: 200))
        let result = stitcher.makeImage()!
        // 이어 붙인 결과는 원본 페이지의 앞부분과 같아야 한다
        #expect(result.width == 64)
        #expect(result.height == 800)
        #expect(result.pixels == viewport(of: long, offset: 0, height: 800).pixels)
    }

    @Test func keepsStickyHeaderAndFooterOnce() {
        let long = page(width: 48, height: 800)
        let stitcher = ScrollStitcher()
        let header = 20, footer = 16, height = 240
        _ = stitcher.add(viewport(of: long, offset: 0, height: height, header: header, footer: footer))
        #expect(stitcher.add(viewport(of: long, offset: 100, height: height, header: header, footer: footer)) == .appended(rows: 100))
        #expect(stitcher.add(viewport(of: long, offset: 180, height: height, header: header, footer: footer)) == .appended(rows: 80))
        let result = stitcher.makeImage()!
        #expect(result.height == height + 180)
        let rowBytes = 48 * 4
        // 맨 위는 머리글, 맨 아래는 바닥글 한 번씩
        #expect(result.pixels[0] == 10)
        #expect(result.pixels[(header - 1) * rowBytes] == 10)
        #expect(result.pixels[header * rowBytes] != 10)
        #expect(result.pixels[(result.height - 1) * rowBytes] == 200)
        #expect(result.pixels[(result.height - footer - 1) * rowBytes] != 200)
        // 내용은 페이지의 0 ..< (height - header - footer + 180) 행과 같다
        let contentRows = height - header - footer + 180
        let content = Array(result.pixels[(header * rowBytes)..<((header + contentRows) * rowBytes)])
        // 첫 장의 내용 영역은 페이지의 header행부터 보였다
        #expect(content == viewport(of: long, offset: header, height: contentRows).pixels)
    }

    @Test func reportsNoMatchWhenScrolledTooFar() {
        let long = page(width: 32, height: 2000)
        let stitcher = ScrollStitcher()
        _ = stitcher.add(viewport(of: long, offset: 0, height: 200))
        #expect(stitcher.add(viewport(of: long, offset: 900, height: 200)) == .noMatch)
        // 그 뒤 제대로 이어지는 장면은 다시 붙는다
        #expect(stitcher.add(viewport(of: long, offset: 150, height: 200)) == .appended(rows: 150))
    }

    @Test func stopsAtMaximumHeight() {
        let long = page(width: 16, height: 3000)
        let stitcher = ScrollStitcher(maxHeight: 500)
        _ = stitcher.add(viewport(of: long, offset: 0, height: 300))
        #expect(stitcher.add(viewport(of: long, offset: 150, height: 300)) == .appended(rows: 150))
        #expect(stitcher.add(viewport(of: long, offset: 300, height: 300)) == .limitReached)
    }

    @Test func roundTripsThroughCGImage() throws {
        let image = page(width: 20, height: 12)
        let cg = try #require(image.makeCGImage())
        let back = try #require(RGBAImage(cgImage: cg))
        #expect(back == image)
    }
}

@Suite struct CaptureFileTests {
    @Test func namesFilesWithTimestamp() {
        let date = Date(timeIntervalSince1970: 1_798_000_000) // 2026-12-23 04:26:40 UTC
        let name = CaptureFileNamer.fileName(prefix: "Screenshot", date: date, ext: "png", timeZone: TimeZone(identifier: "UTC")!)
        #expect(name == "Screenshot 2026-12-23 at 04.26.40.png")
    }

    @Test func avoidsExistingNames() {
        let folder = URL(fileURLWithPath: "/tmp/caps")
        let taken: Set<String> = ["a.png", "a 2.png"]
        let url = CaptureFileNamer.uniqueURL(in: folder, fileName: "a.png") { taken.contains($0.lastPathComponent) }
        #expect(url.lastPathComponent == "a 3.png")
    }

    @Test func writesAnimatedGIF() throws {
        let frames = (0..<3).compactMap { index -> CGImage? in
            var pixels = [UInt8](repeating: UInt8(index * 80), count: 8 * 8 * 4)
            for i in stride(from: 3, to: pixels.count, by: 4) { pixels[i] = 255 }
            return RGBAImage(width: 8, height: 8, pixels: pixels).makeCGImage()
        }
        let url = FileManager.default.temporaryDirectory.appending(path: "test-\(UUID().uuidString).gif")
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(GIFWriter.write(frames: frames, delay: 0.1, to: url))
        let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
        #expect(CGImageSourceGetCount(source) == 3)
    }
}

@Suite struct AnnotationGeometryTests {
    @Test func constrainsLinesTo45Degrees() {
        let end = AnnotationGeometry.constrainedLineEnd(from: .zero, to: CGPoint(x: 100, y: 10))
        #expect(abs(end.y) < 0.001)
        #expect(abs(end.x - hypot(100, 10)) < 0.001)
        let diagonal = AnnotationGeometry.constrainedLineEnd(from: .zero, to: CGPoint(x: 50, y: 45))
        #expect(abs(diagonal.x - diagonal.y) < 0.001)
    }

    @Test func squaresRectangles() {
        let end = AnnotationGeometry.constrainedSquareEnd(from: CGPoint(x: 10, y: 10), to: CGPoint(x: -30, y: 25))
        #expect(end == CGPoint(x: -30, y: 50))
    }

    @Test func measuresDistanceToSegment() {
        let d = AnnotationGeometry.distance(from: CGPoint(x: 5, y: 3), toSegment: .zero, CGPoint(x: 10, y: 0))
        #expect(abs(d - 3) < 0.001)
        let beyond = AnnotationGeometry.distance(from: CGPoint(x: 13, y: 4), toSegment: .zero, CGPoint(x: 10, y: 0))
        #expect(abs(beyond - 5) < 0.001)
    }

    @Test func arrowHeadPointsAtEnd() {
        let head = AnnotationGeometry.arrowHead(from: .zero, to: CGPoint(x: 100, y: 0), lineWidth: 4)
        #expect(head[0] == CGPoint(x: 100, y: 0))
        #expect(head[1].x < 100 && head[2].x < 100)
        #expect(abs(head[1].y + head[2].y) < 0.001)
    }

    @Test func fitsContentIntoView() {
        #expect(AnnotationGeometry.fitScale(content: CGSize(width: 2000, height: 1000), in: CGSize(width: 1000, height: 1000)) == 0.5)
        #expect(AnnotationGeometry.fitScale(content: CGSize(width: 200, height: 100), in: CGSize(width: 1000, height: 1000)) == 1)
    }
}
