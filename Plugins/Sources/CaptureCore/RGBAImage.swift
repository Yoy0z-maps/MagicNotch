import CoreGraphics
import Foundation

/// RGBA 8비트 이미지. 스크롤 캡처에서 행 단위로 비교·이어 붙이는 데 쓴다.
public struct RGBAImage: Equatable, Sendable {
    public let width: Int
    public let height: Int
    /// 위쪽 행부터, 한 행에 width × 4바이트
    public var pixels: [UInt8]

    public var bytesPerRow: Int { width * 4 }

    public init(width: Int, height: Int, pixels: [UInt8]) {
        precondition(pixels.count == width * height * 4, "픽셀 수가 크기와 맞지 않습니다")
        self.width = width
        self.height = height
        self.pixels = pixels
    }

    public init?(cgImage: CGImage) {
        let width = cgImage.width, height = cgImage.height
        guard width > 0, height > 0 else { return nil }
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            // CGContext의 원점은 왼쪽 아래지만, 메모리의 첫 행이 이미지의 맨 위 행이 되도록 그대로 그린다
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }
        self.init(width: width, height: height, pixels: pixels)
    }

    public func makeCGImage() -> CGImage? {
        let data = Data(pixels) as CFData
        guard let provider = CGDataProvider(data: data) else { return nil }
        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: bytesPerRow,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }

    /// 한 행의 지문. 색을 조금 뭉개(채널당 상위 5비트) 렌더링의 미세한 차이에 덜 민감하게 하고,
    /// 오른쪽 끝(스크롤 막대가 나타나는 자리)은 빼고 계산한다.
    func rowSignature(_ y: Int, ignoringRight margin: Int) -> UInt64 {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        let start = y * bytesPerRow
        let end = start + max(4, (width - margin)) * 4
        pixels.withUnsafeBufferPointer { buffer in
            var index = start
            while index < end {
                hash = (hash ^ UInt64(buffer[index] >> 3)) &* 0x100_0000_01b3
                index += 1
            }
        }
        return hash
    }
}
