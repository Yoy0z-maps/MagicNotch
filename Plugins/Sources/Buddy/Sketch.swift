import AppKit
import BuddyCore

/// 캐릭터 한 장을 그리는 붓. 좌표는 pt, 왼쪽 아래가 (0, 0), 캐릭터는 오른쪽을 본다.
struct Sketch {
    typealias P = CGPoint

    let context: CGContext
    /// 몸 색. 템플릿 이미지면 검정(시스템이 칠한다), 색 이펙트를 쓰면 메뉴 막대 글자색
    let ink: NSColor
    /// 이펙트에 색을 입힐지
    let colorful: Bool
    /// 한 바퀴 안에서의 위치 0..<1. 모든 움직임은 1에서 0으로 끊김 없이 이어져야 한다.
    let phase: CGFloat
    let tier: BuddyTier

    var level: Int { tier.rawValue }

    /// -1...1로 흔들리는 값. `turns`는 한 바퀴에 흔들리는 횟수(정수), `shift`는 어긋남(바퀴 단위)
    func wave(_ turns: Int = 1, shift: CGFloat = 0) -> CGFloat {
        sin((phase * CGFloat(turns) + shift) * 2 * .pi)
    }

    /// 0..<1로 흘러가는 값 (입자용)
    func flow(_ shift: CGFloat, turns: Int = 1) -> CGFloat {
        let value = phase * CGFloat(turns) + shift
        return value - floor(value)
    }

    // MARK: 칠하기

    private func use(_ color: NSColor?, _ alpha: CGFloat) {
        let base = colorful ? (color ?? ink) : ink
        let cg = base.withAlphaComponent(base.alphaComponent * alpha).cgColor
        context.setFillColor(cg)
        context.setStrokeColor(cg)
    }

    func fill(_ path: CGPath, _ color: NSColor? = nil, alpha: CGFloat = 1) {
        use(color, alpha)
        context.addPath(path)
        context.fillPath()
    }

    func stroke(_ path: CGPath, _ width: CGFloat, _ color: NSColor? = nil, alpha: CGFloat = 1) {
        use(color, alpha)
        context.setLineWidth(width)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.addPath(path)
        context.strokePath()
    }

    /// 그린 곳을 도려낸다 (눈, 무늬 경계). 전체가 투명 레이어 안에서 그려지므로 뒤 배경은 지워지지 않는다.
    func cut(_ draw: () -> Void) {
        context.saveGState()
        context.setBlendMode(.destinationOut)
        draw()
        context.restoreGState()
    }

    func at(_ x: CGFloat, _ y: CGFloat, rotate degrees: CGFloat = 0, scale: CGFloat = 1, _ draw: () -> Void) {
        context.saveGState()
        context.translateBy(x: x, y: y)
        context.rotate(by: degrees * .pi / 180)
        context.scaleBy(x: scale, y: scale)
        draw()
        context.restoreGState()
    }

    // MARK: 모양

    func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, rotate degrees: CGFloat = 0) -> CGPath {
        var t = CGAffineTransform(translationX: x, y: y).rotated(by: degrees * .pi / 180)
        return CGPath(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2), transform: &t)
    }

    func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: NSColor? = nil, alpha: CGFloat = 1) {
        fill(oval(x, y, r, r), color, alpha: alpha)
    }

    func polygon(_ points: [P]) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: points)
        path.closeSubpath()
        return path
    }

    /// 점들을 부드럽게 잇는 곡선 (Catmull–Rom)
    func curve(_ p: [P], closed: Bool = false) -> CGPath {
        let path = CGMutablePath()
        guard p.count > 1 else { return path }
        let n = p.count
        func point(_ i: Int) -> P { closed ? p[(i % n + n) % n] : p[min(max(i, 0), n - 1)] }
        path.move(to: p[0])
        for i in 0..<(closed ? n : n - 1) {
            let a = point(i - 1), b = point(i), c = point(i + 1), d = point(i + 2)
            path.addCurve(to: c, control1: P(x: b.x + (c.x - a.x) / 6, y: b.y + (c.y - a.y) / 6),
                          control2: P(x: c.x - (d.x - b.x) / 6, y: c.y - (d.y - b.y) / 6))
        }
        if closed { path.closeSubpath() }
        return path
    }

    /// 두 마디 다리. `swing`은 앞(+)·뒤(-)로 벌어진 각도, `bend`는 무릎을 굽힌 각도
    func leg(_ x: CGFloat, _ y: CGFloat, length: CGFloat, swing: CGFloat, bend: CGFloat, width: CGFloat, alpha: CGFloat = 1) {
        let a = swing * .pi / 180, b = (swing + bend) * .pi / 180
        let knee = P(x: x + sin(a) * length * 0.5, y: y - cos(a) * length * 0.5)
        let foot = P(x: knee.x + sin(b) * length * 0.5, y: knee.y - cos(b) * length * 0.5)
        let path = CGMutablePath()
        path.addLines(between: [P(x: x, y: y), knee, foot])
        stroke(path, width, alpha: alpha)
    }

    /// 네 꼭짓점 반짝이 (앱 아이콘과 같은 곡률)
    func sparkle(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: NSColor? = nil, alpha: CGFloat = 1, rotate: CGFloat = 0) {
        guard size > 0.2 else { return }
        at(x, y, rotate: rotate) {
            let r = size / 2, k = r * 0.12
            let path = CGMutablePath()
            path.move(to: P(x: 0, y: r))
            path.addQuadCurve(to: P(x: r, y: 0), control: P(x: k, y: k))
            path.addQuadCurve(to: P(x: 0, y: -r), control: P(x: k, y: -k))
            path.addQuadCurve(to: P(x: -r, y: 0), control: P(x: -k, y: -k))
            path.addQuadCurve(to: P(x: 0, y: r), control: P(x: -k, y: k))
            fill(path, color, alpha: alpha)
        }
    }

    /// 왼쪽으로 뻗는 불꽃. (x, y)는 불꽃이 시작하는 곳
    func flame(_ x: CGFloat, _ y: CGFloat, length: CGFloat, height: CGFloat, angle: CGFloat = 0) {
        let tip = wave(3) * height * 0.22
        at(x, y, rotate: angle) {
            func tongue(_ l: CGFloat, _ h: CGFloat) -> CGPath {
                curve([P(x: 0, y: h * 0.32), P(x: -l * 0.35, y: h * 0.5), P(x: -l, y: tip),
                       P(x: -l * 0.35, y: -h * 0.5), P(x: 0, y: -h * 0.32)], closed: true)
            }
            fill(tongue(length, height), .systemOrange, alpha: colorful ? 1 : 0.55)
            fill(tongue(length * 0.58, height * 0.55), .systemYellow)
        }
    }

    // MARK: 함께 쓰는 이펙트

    /// 뒤로 흘러가는 속도선
    func speedLines(x: CGFloat, ys: [CGFloat], length: CGFloat = 4) {
        for (i, y) in ys.prefix(level).enumerated() {
            let t = flow(CGFloat(i) * 0.37)
            let path = CGMutablePath()
            let right = x - t * 3.5
            path.addLines(between: [P(x: max(0.6, right - length * (1 - t * 0.5)), y: y), P(x: max(0.7, right), y: y)])
            stroke(path, 1, .systemTeal, alpha: 0.85 * (1 - t))
        }
    }

    /// 발밑에서 뒤로 피어오르는 먼지. 가장 바쁠 때는 발에 불이 붙는다
    func dust(x: CGFloat, y: CGFloat = 1.6) {
        guard tier >= .busy else { return }
        if tier == .blazing {
            // 발에 불이 붙은 것처럼
            flame(x + 1.4, y + 1.2, length: 7.6 + wave(2) * 0.8, height: 4, angle: -6)
            flame(x + 9, y + 0.4, length: 4.2 + wave(2, shift: 0.5) * 0.6, height: 2.4, angle: -8)
            return
        }
        for i in 0..<(level + 1) {
            let t = flow(CGFloat(i) / CGFloat(level + 1))
            dot(x - t * 6, y + t * 2.4, 0.6 + t * 1.1, .systemGray, alpha: 0.75 * (1 - t))
        }
    }

    /// 머리에서 튀는 땀방울
    func sweat(x: CGFloat, y: CGFloat) {
        guard tier >= .busy else { return }
        for i in 0..<(level - 1) {
            let t = flow(CGFloat(i) * 0.5)
            let px = x - t * 3.4, py = y + sin(t * .pi) * 1.8
            fill(oval(px, py, 0.95, 0.6, rotate: -35), .systemCyan, alpha: 1 - t * 0.7)
        }
    }
}
