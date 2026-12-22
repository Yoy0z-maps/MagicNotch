import AppKit

/// 메뉴 막대 아이콘: 앱 아이콘과 같은 모양의 마법봉(선만 있는 봉 + 떨어진 반짝이).
/// 템플릿 이미지라 메뉴 막대의 밝기·강조 색에 맞춰 시스템이 색을 칠한다.
/// 벡터로 그리므로 1x·2x 화면 모두에서 선명하다.
enum MenuBarIcon {
    static let image: NSImage = {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { _ in
            NSColor.black.setStroke()
            NSColor.black.setFill()
            drawWand(from: NSPoint(x: 2.4, y: 2.4), to: NSPoint(x: 11.0, y: 11.0))
            sparkle(center: NSPoint(x: 14.3, y: 14.3), size: 6.6).fill()
            sparkle(center: NSPoint(x: 5.2, y: 14.6), size: 3.2).fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Magic Notch"
        return image
    }()

    /// 손잡이 끝(from) → 봉 끝(to). 둥근 모서리 직사각형 테두리와 끝부분을 나누는 선 하나.
    private static func drawWand(from: NSPoint, to: NSPoint) {
        let length = hypot(to.x - from.x, to.y - from.y)
        let thickness: CGFloat = 3.6
        let capLength: CGFloat = 3.4
        let lineWidth: CGFloat = 1.3

        let body = NSBezierPath(roundedRect: NSRect(x: 0, y: -thickness / 2, width: length, height: thickness),
                                xRadius: 1.0, yRadius: 1.0)
        body.move(to: NSPoint(x: length - capLength, y: -thickness / 2))
        body.line(to: NSPoint(x: length - capLength, y: thickness / 2))
        body.lineWidth = lineWidth
        body.lineJoinStyle = .round
        body.lineCapStyle = .round

        var transform = AffineTransform(translationByX: from.x, byY: from.y)
        transform.rotate(byRadians: atan2(to.y - from.y, to.x - from.x))
        body.transform(using: transform)
        body.stroke()
    }

    /// 네 꼭짓점 반짝이 (앱 아이콘의 Sparkle과 같은 곡률)
    private static func sparkle(center c: NSPoint, size: CGFloat, pinch: CGFloat = 0.12) -> NSBezierPath {
        let r = size / 2
        let points = [NSPoint(x: c.x, y: c.y + r), NSPoint(x: c.x + r, y: c.y),
                      NSPoint(x: c.x, y: c.y - r), NSPoint(x: c.x - r, y: c.y)]
        let path = NSBezierPath()
        path.move(to: points[0])
        for i in 0..<4 {
            let a = points[i], b = points[(i + 1) % 4]
            let control = NSPoint(x: c.x + (a.x + b.x - 2 * c.x) * pinch, y: c.y + (a.y + b.y - 2 * c.y) * pinch)
            // 2차 곡선을 3차 곡선으로 바꿔 그린다
            path.curve(to: b,
                       controlPoint1: NSPoint(x: a.x + (control.x - a.x) * 2 / 3, y: a.y + (control.y - a.y) * 2 / 3),
                       controlPoint2: NSPoint(x: b.x + (control.x - b.x) * 2 / 3, y: b.y + (control.y - b.y) * 2 / 3))
        }
        path.close()
        return path
    }
}
