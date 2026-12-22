import Foundation

/// 스크롤하며 찍은 화면들을 세로로 이어 붙인다.
///
/// 연속한 두 장에서 위아래로 움직이지 않은 행(고정 머리글·바닥글)을 먼저 찾고, 그 사이 내용 영역에서
/// 앞 장의 아래쪽과 새 장의 위쪽이 가장 잘 겹치는 거리(스크롤한 픽셀 수)를 찾아 새로 드러난 행만 붙인다.
public final class ScrollStitcher {
    public enum AddResult: Equatable {
        /// 첫 장
        case first
        /// 새 행을 붙였다
        case appended(rows: Int)
        /// 앞 장과 같다 (스크롤이 끝났거나 아직 움직이지 않았다)
        case unchanged
        /// 겹치는 곳을 찾지 못했다 (너무 빨리 스크롤했거나 내용이 바뀌었다)
        case noMatch
        /// 최대 높이에 닿았다
        case limitReached
    }

    public let maxHeight: Int
    /// 겹침으로 인정하는 최소 일치 비율
    public var minimumScore = 0.85

    private var last: RGBAImage?
    private var lastSignatures: [UInt64] = []
    /// 지금까지 붙인 행 (머리글 + 내용, 바닥글은 마지막에 붙인다)
    private var body: [UInt8] = []
    private var bodyHeight = 0
    private var header = 0
    private var footer = 0
    private var fixedRowsKnown = false
    private var margin = 0

    public init(maxHeight: Int = 30_000) {
        self.maxHeight = maxHeight
    }

    /// 지금까지 만든 이미지 높이 (바닥글 포함)
    public var height: Int { bodyHeight + (fixedRowsKnown ? footer : 0) }
    public var frameCount: Int { last == nil ? 0 : 1 + appendedFrames }
    private var appendedFrames = 0

    public func add(_ frame: RGBAImage) -> AddResult {
        guard let last else {
            self.last = frame
            margin = min(max(frame.width / 30, 8), 48)
            lastSignatures = signatures(of: frame)
            body = frame.pixels
            bodyHeight = frame.height
            return .first
        }
        guard frame.width == last.width, frame.height == last.height else { return .noMatch }
        let rows = signatures(of: frame)
        if rows == lastSignatures { return .unchanged }
        let h = frame.height

        if !fixedRowsKnown {
            var top = 0
            while top < h, rows[top] == lastSignatures[top] { top += 1 }
            var bottom = 0
            while bottom < h - top, rows[h - 1 - bottom] == lastSignatures[h - 1 - bottom] { bottom += 1 }
            // 거의 모든 행이 그대로면 (깜박이는 커서 등) 아직 스크롤하지 않은 것으로 본다
            if h - top - bottom < max(8, h / 20) { return .unchanged }
            header = top
            footer = bottom
            fixedRowsKnown = true
            // 첫 장 전체를 넣어 두었으니 바닥글은 빼 두고 마지막에 붙인다
            body.removeLast(footer * frame.bytesPerRow)
            bodyHeight -= footer
        }

        let contentTop = header
        let contentHeight = h - header - footer
        guard contentHeight > 1, let shift = bestShift(previous: lastSignatures, current: rows,
                                                       top: contentTop, height: contentHeight) else {
            return .noMatch
        }
        if shift == 0 {
            self.last = frame
            lastSignatures = rows
            return .unchanged
        }
        // 새로 드러난 행: 내용 영역의 맨 아래 shift개
        let start = (contentTop + contentHeight - shift) * frame.bytesPerRow
        let end = (contentTop + contentHeight) * frame.bytesPerRow
        body.append(contentsOf: frame.pixels[start..<end])
        bodyHeight += shift
        appendedFrames += 1
        self.last = frame
        lastSignatures = rows
        return height >= maxHeight ? .limitReached : .appended(rows: shift)
    }

    /// 지금까지 이어 붙인 이미지 (마지막 장의 바닥글 포함)
    public func makeImage() -> RGBAImage? {
        guard let last else { return nil }
        var pixels = body
        var total = bodyHeight
        if fixedRowsKnown, footer > 0 {
            let start = (last.height - footer) * last.bytesPerRow
            pixels.append(contentsOf: last.pixels[start...])
            total += footer
        }
        return RGBAImage(width: last.width, height: total, pixels: pixels)
    }

    private func signatures(of frame: RGBAImage) -> [UInt64] {
        (0..<frame.height).map { frame.rowSignature($0, ignoringRight: margin) }
    }

    /// 앞 장의 내용을 위로 `shift`만큼 올렸을 때 새 장과 가장 잘 맞는 `shift`
    func bestShift(previous: [UInt64], current: [UInt64], top: Int, height: Int) -> Int? {
        let minimumOverlap = max(4, min(40, height / 4))
        var best: (shift: Int, score: Double)?
        // 겹침 0인 경우(같은 위치)는 이미 위에서 걸렀다. 위로 스크롤(내용이 아래로 움직임)은 지원하지 않는다.
        for shift in 0...(height - minimumOverlap) {
            let overlap = height - shift
            var matches = 0
            for k in 0..<overlap where previous[top + shift + k] == current[top + k] {
                matches += 1
            }
            let score = Double(matches) / Double(overlap)
            if score > (best?.score ?? 0) + 0.0001 { best = (shift, score) }
            if score == 1 { break }
        }
        guard let best, best.score >= minimumScore else { return nil }
        return best.shift
    }
}
