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

    /// 이미지 영역을 보기 크기에 맞추는 배율 (최대 1배)
    public static func fitScale(content: CGSize, in available: CGSize) -> CGFloat {
        guard content.width > 0, content.height > 0, available.width > 0, available.height > 0 else { return 1 }
        return min(1, available.width / content.width, available.height / content.height)
    }
}
