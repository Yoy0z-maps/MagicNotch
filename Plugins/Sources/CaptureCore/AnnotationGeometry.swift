import CoreGraphics
import Foundation

/// 주석 도형 계산 (화면 그리기와 내보내기가 같이 쓴다)
public enum AnnotationGeometry {
    /// 두 점으로 만든 사각형
    public static func rect(from a: CGPoint, to b: CGPoint) -> CGRect {
        CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
    }

    /// Shift를 누른 채 그릴 때: 선은 45° 단위, 사각형·타원은 정사각형
    public static func constrainedLineEnd(from start: CGPoint, to end: CGPoint) -> CGPoint {
        let dx = end.x - start.x, dy = end.y - start.y
        let length = hypot(dx, dy)
        guard length > 0 else { return end }
        let angle = (atan2(dy, dx) / (.pi / 4)).rounded() * (.pi / 4)
        return CGPoint(x: start.x + cos(angle) * length, y: start.y + sin(angle) * length)
    }

    public static func constrainedSquareEnd(from start: CGPoint, to end: CGPoint) -> CGPoint {
        let side = max(abs(end.x - start.x), abs(end.y - start.y))
        return CGPoint(x: start.x + (end.x >= start.x ? side : -side), y: start.y + (end.y >= start.y ? side : -side))
    }

    /// 화살표 머리 삼각형의 세 꼭짓점 (끝점, 왼쪽 날개, 오른쪽 날개)
    public static func arrowHead(from start: CGPoint, to end: CGPoint, lineWidth: CGFloat) -> [CGPoint] {
        let angle = atan2(end.y - start.y, end.x - start.x)
        let length = min(max(lineWidth * 4.5, 14), hypot(end.x - start.x, end.y - start.y) * 0.6)
        let spread: CGFloat = .pi / 7
        let left = CGPoint(x: end.x - cos(angle - spread) * length, y: end.y - sin(angle - spread) * length)
        let right = CGPoint(x: end.x - cos(angle + spread) * length, y: end.y - sin(angle + spread) * length)
        return [end, left, right]
    }

    /// 화살표 몸통이 끝나는 곳 (머리 안쪽까지만 그려 끝이 뭉툭해지지 않게)
    public static func arrowShaftEnd(from start: CGPoint, to end: CGPoint, lineWidth: CGFloat) -> CGPoint {
        let head = arrowHead(from: start, to: end, lineWidth: lineWidth)
        return CGPoint(x: (head[1].x + head[2].x) / 2, y: (head[1].y + head[2].y) / 2)
    }

    /// 점과 선분 사이 거리
    public static func distance(from point: CGPoint, toSegment a: CGPoint, _ b: CGPoint) -> CGFloat {
        let dx = b.x - a.x, dy = b.y - a.y
        let lengthSquared = dx * dx + dy * dy
        guard lengthSquared > 0 else { return hypot(point.x - a.x, point.y - a.y) }
        let t = max(0, min(1, ((point.x - a.x) * dx + (point.y - a.y) * dy) / lengthSquared))
        return hypot(point.x - (a.x + t * dx), point.y - (a.y + t * dy))
    }

    // MARK: 손으로 긋는 선 (형광펜)

    /// 끌 때 새 점을 넣을지: 마지막 점에서 `minimumStep` 이상 떨어졌을 때만 (점이 너무 촘촘하면 선이 떨린다)
    public static func shouldAppend(_ point: CGPoint, after last: CGPoint?, minimumStep: CGFloat) -> Bool {
        guard let last else { return true }
        return hypot(point.x - last.x, point.y - last.y) >= minimumStep
    }

    /// 점들을 감싸는 사각형
    public static func bounds(of points: [CGPoint]) -> CGRect {
        guard let first = points.first else { return .null }
        var minX = first.x, minY = first.y, maxX = first.x, maxY = first.y
        for p in points.dropFirst() {
            minX = min(minX, p.x); minY = min(minY, p.y)
            maxX = max(maxX, p.x); maxY = max(maxY, p.y)
        }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// 꺾은선의 길이
    public static func length(of points: [CGPoint]) -> CGFloat {
        zip(points, points.dropFirst()).reduce(0) { $0 + hypot($1.1.x - $1.0.x, $1.1.y - $1.0.y) }
    }

    /// 점과 꺾은선 사이의 가장 가까운 거리 (점이 하나면 그 점까지)
    public static func distance(from point: CGPoint, toPolyline points: [CGPoint]) -> CGFloat {
        guard let first = points.first else { return .infinity }
        guard points.count > 1 else { return hypot(point.x - first.x, point.y - first.y) }
        return zip(points, points.dropFirst()).map { distance(from: point, toSegment: $0.0, $0.1) }.min() ?? .infinity
    }

    /// 점들을 잇는 매끄러운 경로. 이웃한 두 점의 가운데를 지나는 2차 곡선으로 이어 마우스 표본의 각을 없앤다.
    public static func smoothPath(through points: [CGPoint]) -> CGPath {
        let path = CGMutablePath()
        guard let first = points.first else { return path }
        path.move(to: first)
        guard points.count > 2 else {
            if points.count == 2 { path.addLine(to: points[1]) } else { path.addLine(to: first) }
            return path
        }
        for i in 1..<points.count - 1 {
            let mid = CGPoint(x: (points[i].x + points[i + 1].x) / 2, y: (points[i].y + points[i + 1].y) / 2)
            path.addQuadCurve(to: mid, control: points[i])
        }
        path.addLine(to: points[points.count - 1])
        return path
    }

    /// 이미지 영역을 보기 크기에 맞추는 배율 (최대 1배)
    public static func fitScale(content: CGSize, in available: CGSize) -> CGFloat {
        guard content.width > 0, content.height > 0, available.width > 0, available.height > 0 else { return 1 }
        return min(1, available.width / content.width, available.height / content.height)
    }
}
