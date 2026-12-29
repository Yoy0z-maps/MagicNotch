import AppKit
import BuddyCore

/// 메뉴 막대에 보일 캐릭터. rawValue는 설정에 저장되므로 바꾸지 않는다.
enum BuddyCharacter: String, CaseIterable, Identifiable {
    case wand, cat, dog, guineaPig, fish, rabbit, dragon, rocket, ufo, ghost

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wand: L("마법봉")
        case .cat: L("고양이")
        case .dog: L("강아지")
        case .guineaPig: L("기니피그")
        case .fish: L("물고기")
        case .rabbit: L("토끼")
        case .dragon: L("용")
        case .rocket: L("로켓")
        case .ufo: L("UFO")
        case .ghost: L("유령")
        }
    }

    /// 그림 크기 (pt). 이펙트가 바뀌어도 너비는 그대로라 옆 아이콘이 움직이지 않는다.
    var size: CGSize {
        switch self {
        case .wand: CGSize(width: 21, height: 18)
        case .ufo, .ghost: CGSize(width: 24, height: 18)
        default: CGSize(width: 28, height: 18)
        }
    }

    func draw(_ s: Sketch) {
        switch self {
        case .wand: wand(s)
        case .cat: cat(s)
        case .dog: dog(s)
        case .guineaPig: guineaPig(s)
        case .fish: fish(s)
        case .rabbit: rabbit(s)
        case .dragon: dragon(s)
        case .rocket: rocket(s)
        case .ufo: ufo(s)
        case .ghost: ghost(s)
        }
    }
}

private typealias P = CGPoint

extension BuddyCharacter {
    // MARK: 마법봉

    /// 앱의 MenuBarIcon과 같은 마법봉. 쉬는 동안은 거의 그대로이고, 바쁠수록 봉이 흔들리고 반짝이가 쏟아진다.
    private func wand(_ s: Sketch) {
        let swing = s.wave() * [0, 3, 6, 10][s.level]
        s.at(2.4, 2.4, rotate: 45 + swing) {
            let length: CGFloat = 12.16, thickness: CGFloat = 3.6
            let path = CGMutablePath()
            path.addRoundedRect(in: CGRect(x: 0, y: -thickness / 2, width: length, height: thickness),
                                cornerWidth: 1, cornerHeight: 1)
            path.move(to: P(x: length - 3.4, y: -thickness / 2))
            path.addLine(to: P(x: length - 3.4, y: thickness / 2))
            s.stroke(path, 1.3)
        }
        let pulse = 1 + s.wave() * 0.12
        s.sparkle(14.3, 14.2, 6.4 * pulse, .systemYellow, rotate: s.wave(2) * [0, 0, 8, 16][s.level])
        s.sparkle(5.2, 14.6, 3.2 * (1 - s.wave() * 0.3), .systemPurple)
        // 봉 끝에서 쏟아지는 반짝이
        let colors: [NSColor] = [.systemPink, .systemTeal, .systemYellow, .systemPurple, .systemOrange, .systemGreen]
        let angles: [CGFloat] = [-38, -62, 8, -20, -80, 100]
        for i in 0..<(s.level * 2) {
            let t = s.flow(CGFloat(i) * 0.41)
            let a = angles[i] * .pi / 180, r = 3 + t * 6.5
            s.sparkle(12.6 + cos(a) * r, 11.8 + sin(a) * r - t * t * 2, 3.4 * sin(t * .pi), colors[i])
        }
    }

    // MARK: 네발 동물

    /// 달리는 네 다리 (먼 쪽 다리는 흐리게)
    private func gallop(_ s: Sketch, front: P, hind: P, length: CGFloat, width: CGFloat, reach: CGFloat) {
        func pair(_ shift: CGFloat, _ alpha: CGFloat) {
            let f = s.wave(shift: shift), h = s.wave(shift: shift + 0.5)
            s.leg(front.x, front.y, length: length, swing: f * reach + 4, bend: -20 - 30 * max(0, s.wave(shift: shift + 0.25)), width: width, alpha: alpha)
            s.leg(hind.x, hind.y, length: length, swing: h * reach - 2, bend: -18 + 26 * max(0, s.wave(shift: shift + 0.75)), width: width, alpha: alpha)
        }
        pair(0.12, 0.55)
        pair(0, 1)
    }

    private func cat(_ s: Sketch) {
        let bob = s.wave(shift: 0.2) * 0.7
        s.speedLines(x: 6.5, ys: [12.5, 5.2, 8.4])
        s.dust(x: 8)
        s.at(0, bob) {
            gallop(s, front: P(x: 17.6, y: 6.6), hind: P(x: 10.4, y: 6.8), length: 5.6, width: 1.7, reach: 46)
            // 꼬리
            let w = s.wave(shift: 0.4)
            s.stroke(s.curve([P(x: 9.4, y: 9), P(x: 6.8, y: 9.6 + w * 0.5), P(x: 5.4, y: 12 + w), P(x: 6.4 + w * 0.8, y: 14.6 + w * 0.6)]), 1.6)
            // 몸
            s.fill(s.curve([P(x: 8.6, y: 8.4), P(x: 11, y: 10.6), P(x: 15, y: 10.2), P(x: 19, y: 11), P(x: 19.4, y: 7.6),
                            P(x: 16.5, y: 6), P(x: 13.5, y: 6.6), P(x: 10, y: 5.6)], closed: true))
            // 머리: 뾰족한 귀 둘
            s.at(21.2, 11.6, rotate: s.wave() * 3) {
                s.fill(s.polygon([P(x: -2.9, y: 0.6), P(x: -2.5, y: 4.9), P(x: 0.1, y: 2.4)]))
                s.fill(s.polygon([P(x: 0.1, y: 2.4), P(x: 2.3, y: 4.9), P(x: 2.8, y: 0.6)]))
                s.fill(s.oval(0, 0, 3.3, 2.8))
                s.cut { s.dot(0.2, 0.4, 0.55); s.dot(2.1, 0.4, 0.5) }
            }
        }
        s.sweat(x: 17.6, y: 15.2)
    }

    private func dog(_ s: Sketch) {
        let bob = s.wave(shift: 0.2) * 0.7
        s.speedLines(x: 6, ys: [12.8, 5.2, 8.6])
        s.dust(x: 8)
        s.at(0, bob) {
            gallop(s, front: P(x: 16.8, y: 6.4), hind: P(x: 10.2, y: 6.4), length: 5.2, width: 2, reach: 42)
            // 살랑거리는 짧은 꼬리
            let w = s.wave(2) * 1.3
            s.stroke(s.curve([P(x: 9, y: 9.4), P(x: 7.2, y: 11), P(x: 6.8 + w, y: 13.6)]), 2)
            s.fill(s.curve([P(x: 8.2, y: 8.4), P(x: 10.4, y: 11), P(x: 14.6, y: 10.8), P(x: 18.4, y: 11.6), P(x: 18.8, y: 7.4),
                            P(x: 15.8, y: 5.6), P(x: 12.8, y: 5.9), P(x: 9.4, y: 5.4)], closed: true))
            s.at(19.8, 12, rotate: s.wave() * 3) {
                s.fill(s.oval(0, 0.2, 3.1, 3))
                // 주둥이와 코
                s.fill(s.curve([P(x: 1, y: 1), P(x: 4.4, y: 0.6), P(x: 5.4, y: -0.6), P(x: 4.2, y: -1.9), P(x: 1, y: -2)], closed: true))
                // 바쁘면 혀를 내민다
                if s.tier >= .brisk {
                    s.fill(s.oval(3.2, -2.9 - abs(s.wave()) * 0.4, 0.85, 1.4, rotate: 10), .systemPink, alpha: s.colorful ? 1 : 0.6)
                }
                s.cut { s.dot(1.5, 1, 0.55) }
                // 펄럭이는 늘어진 귀
                let flap = s.wave(shift: 0.3) * 16
                s.at(-1, 2.2, rotate: -14 - flap) {
                    s.cut { s.fill(s.oval(-0.5, -2.5, 2, 3.3)) }
                    s.fill(s.oval(-0.6, -2.4, 1.4, 2.8))
                }
            }
        }
        s.sweat(x: 16.4, y: 15.6)
    }

    private func guineaPig(_ s: Sketch) {
        let bob = abs(s.wave()) * 0.7
        s.speedLines(x: 6, ys: [11.4, 5.4, 8.4])
        s.dust(x: 8)
        // 짧은 다리는 두 배로 종종거린다
        for (i, x) in [10.2, 13, 18.4, 21].enumerated() {
            let w = s.wave(2, shift: CGFloat(i) * 0.5)
            let foot = CGMutablePath()
            foot.addLines(between: [P(x: x, y: 5), P(x: x + w * 1.5, y: 2.2 + max(0, s.wave(2, shift: CGFloat(i) * 0.5 + 0.25)) * 1.1)])
            s.stroke(foot, 1.9)
        }
        s.at(0, bob) {
            // 꼬리 없는 감자 몸매
            let body = s.curve([P(x: 7, y: 7.4), P(x: 9, y: 11.8), P(x: 14, y: 13.2), P(x: 19.6, y: 13.8), P(x: 23.8, y: 12.2),
                                P(x: 25.8, y: 8.8), P(x: 24.6, y: 5.6), P(x: 20, y: 4), P(x: 14, y: 3.8), P(x: 9.2, y: 4.2)], closed: true)
            s.fill(body)
            // 허리의 밝은 무늬
            s.context.saveGState()
            s.context.addPath(body)
            s.context.clip()
            s.cut { s.stroke(s.curve([P(x: 14.4, y: 14.5), P(x: 13, y: 9), P(x: 14.2, y: 3)]), 3.6, alpha: 0.6) }
            s.context.restoreGState()
            // 귀, 눈, 볼
            s.cut { s.fill(s.oval(18.4, 11.4, 1.7, 2.1, rotate: -30)) }
            s.fill(s.oval(18.2, 11.6, 1.1, 1.5, rotate: -30))
            s.cut {
                s.dot(22, 10.2, 0.85)
                s.stroke(s.curve([P(x: 25.6, y: 7.4), P(x: 24.4, y: 7), P(x: 23.8, y: 7.4)]), 0.6)
            }
        }
        s.sweat(x: 16.6, y: 14.8)
    }

    private func rabbit(_ s: Sketch) {
        // 한 바퀴에 한 번 깡충
        let hop = max(0, s.wave(shift: -0.05))
        let lean = s.wave(shift: 0.2) * 9
        s.speedLines(x: 6, ys: [11.6, 5, 8.2])
        s.dust(x: 9)
        s.at(14, 6.2 + hop * 2.2, rotate: lean) {
            // 뒷다리와 앞다리: 뛸 때 뒤로·앞으로 쭉 편다
            s.leg(-3.4, -0.8, length: 5.6, swing: 30 - hop * 95, bend: 38 - hop * 20, width: 2.1)
            s.leg(3.6, -1, length: 4.6, swing: -14 + hop * 66, bend: -8, width: 1.6)
            s.leg(2.6, -1, length: 4.4, swing: -24 + hop * 60, bend: -8, width: 1.5, alpha: 0.55)
            s.dot(-6.4, 1.6, 1.6)
            s.fill(s.oval(-1.6, 0.6, 4.8, 3.2, rotate: 6))
            s.fill(s.oval(2.6, 0.8, 3, 2.4, rotate: 20))
            // 긴 귀 둘
            let ear = hop * 46
            s.at(5.4, 4.8, rotate: 24 + ear) { s.fill(s.oval(0, 2.4, 1, 2.8), alpha: 0.6) }
            s.at(4.8, 4.8, rotate: 4 + ear + 24) { s.fill(s.oval(0, 2.5, 1.1, 2.9)) }
            s.fill(s.oval(6.2, 3.2, 2.9, 2.4))
            s.cut { s.dot(7.2, 3.7, 0.55) }
        }
    }

    // MARK: 물고기

    private func fish(_ s: Sketch) {
        // 머리는 거의 그대로, 꼬리로 갈수록 크게 헤엄친다
        let power = [1.1, 1.5, 1.9, 2.3][s.level]
        func y(_ x: CGFloat) -> CGFloat {
            let k = (24 - x) / 18
            return 8.6 + s.wave(shift: k * 0.42) * power * k * k + s.wave() * 0.35
        }
        func side(_ x: CGFloat, _ h: CGFloat) -> P { P(x: x, y: y(x) + h) }
        // 꼬리지느러미
        s.fill(s.curve([side(9.6, 0), side(5.6, 4.3), side(4.2, 4.2), side(6.2, 0), side(4.2, -4.2), side(5.6, -4.3)], closed: true))
        // 등·배 지느러미
        s.fill(s.curve([side(19, 3.4), side(15.4, 6.6), side(12.6, 5.6), side(12.4, 2.4)], closed: true), alpha: 0.6)
        s.fill(s.curve([side(17, -3.2), side(14, -6), side(12.6, -5), side(13, -2.4)], closed: true), alpha: 0.6)
        let body = s.curve([side(8.6, 0.8), side(13, 3.6), side(18, 4.6), side(22.4, 3), side(24.6, 0),
                            side(22.4, -2.8), side(18, -4.2), side(13, -3.3), side(8.6, -0.8)], closed: true)
        s.fill(body)
        // 줄무늬 둘 (흰동가리)
        s.context.saveGState()
        s.context.addPath(body)
        s.context.clip()
        s.cut {
            s.stroke(s.curve([side(18.6, 5), side(17.8, 0), side(18.6, -5)]), 1.5, alpha: 0.85)
            s.stroke(s.curve([side(13, 5), side(12.4, 0), side(13, -5)]), 1.3, alpha: 0.85)
        }
        s.context.restoreGState()
        s.cut { s.dot(21.4, y(21.4) + 1.1, 0.75) }
        // 입에서 나오는 공기 방울
        let starts: [CGFloat] = [24.6, 25.6, 23.8, 26]
        for i in 0..<(s.level + 1) {
            let t = s.flow(CGFloat(i) * 0.31)
            s.stroke(s.oval(starts[i] + sin(t * 9 + CGFloat(i)) * 0.8, 10 + t * 7, 0.6 + t * 0.7, 0.6 + t * 0.7), 0.8, .systemCyan, alpha: 1 - t * t)
        }
        // 뒤로 밀려나는 물살
        s.speedLines(x: 4.4, ys: [3, 14.6, 1.4], length: 3.6)
    }

    // MARK: 용

    private func dragon(_ s: Sketch) {
        let flap = s.wave()
        let lift = -flap * 0.9
        s.at(0, lift + 0.5, scale: 0.93) {
            // 먼 쪽 날개
            wing(s, x: 11.6, y: 9.4, flap: flap * 0.85, alpha: 0.5)
            // 꼬리 (끝은 화살촉)
            let t = s.wave(shift: 0.3)
            s.stroke(s.curve([P(x: 9.4, y: 7.6), P(x: 6.6, y: 6.2), P(x: 4.2, y: 6.6 + t), P(x: 2.4, y: 8.4 + t * 1.2)]), 1.7)
            s.at(2.2, 8.7 + t * 1.2, rotate: 130) { s.fill(s.polygon([P(x: 2.6, y: 0), P(x: -0.8, y: 1.9), P(x: -0.8, y: -1.9)])) }
            // 몸과 목
            s.fill(s.oval(11.8, 7.3, 4.4, 2.6, rotate: 8))
            s.stroke(s.curve([P(x: 14, y: 7.8), P(x: 16.4, y: 9), P(x: 17.4, y: 11.4)]), 2.9)
            // 접은 발
            s.leg(10, 5.8, length: 3.2, swing: -40, bend: 30, width: 1.3)
            s.leg(13.6, 5.8, length: 2.8, swing: -30, bend: 40, width: 1.3)
            // 머리: 뿔, 벌어지는 입
            s.at(18, 12.2) {
                let open: CGFloat = [0, 5, 13, 20][s.level]
                s.fill(s.polygon([P(x: -1.4, y: 1), P(x: -4.4, y: 3.6), P(x: 0.4, y: 2)]))
                s.fill(s.oval(0, 0, 2.3, 2))
                s.at(0.6, 0.1, rotate: open * 0.5) { s.fill(s.curve([P(x: 0, y: 1.7), P(x: 3.6, y: 1.1), P(x: 4, y: 0.1), P(x: 0, y: -0.2)], closed: true)) }
                s.at(0.6, -0.1, rotate: -open) { s.fill(s.curve([P(x: 0, y: 0.1), P(x: 3.4, y: -0.1), P(x: 3, y: -1), P(x: 0, y: -1.6)], closed: true)) }
                s.cut { s.dot(0.7, 0.8, 0.5) }
            }
            // 가까운 날개
            wing(s, x: 11, y: 9, flap: flap, alpha: 1)
            // 불 뿜기: 바쁠수록 크게
            if s.tier >= .brisk {
                let length: CGFloat = [0, 3, 4.6, 5.6][s.level] + s.wave(2) * 0.4
                s.flame(22.4, 11.8, length: length, height: [0, 2.6, 4, 5.4][s.level], angle: 172)
            }
        }
        if s.tier == .blazing {
            for i in 0..<3 {
                let t = s.flow(CGFloat(i) / 3)
                s.dot(23 + t * 4.4, 9 - t * 6 + CGFloat(i), 0.75 * (1 - t * 0.6), .systemRed, alpha: 1 - t)
            }
        }
    }

    private func wing(_ s: Sketch, x: CGFloat, y: CGFloat, flap: CGFloat, alpha: CGFloat) {
        // flap 1이면 위로, -1이면 아래로
        let tip = P(x: x - 5.4, y: y + 1.4 + flap * 6)
        let bone = P(x: x + 0.8, y: y + 1.6 + flap * 4.6)
        let path = CGMutablePath()
        path.move(to: P(x: x + 2.2, y: y - 0.4))
        path.addQuadCurve(to: tip, control: P(x: bone.x + 0.6, y: bone.y + flap * 2.4))
        path.addQuadCurve(to: P(x: x - 3.6, y: y + flap * 2.6), control: P(x: x - 3.6, y: y + 0.9 + flap * 3.9))
        path.addQuadCurve(to: P(x: x - 2.4, y: y - 0.8), control: P(x: x - 1.9, y: y + flap * 1.8))
        path.closeSubpath()
        if alpha == 1 { s.cut { s.stroke(path, 1.1) } }
        s.fill(path, alpha: alpha)
    }

    // MARK: 로켓

    private func rocket(_ s: Sketch) {
        // 스쳐 지나가는 별
        let ys: [CGFloat] = [15.4, 2.6, 13.2, 4.6, 16.4]
        for i in 0..<(s.level + 2) {
            let t = s.flow(CGFloat(i) * 0.37)
            let x = 27 - t * 26
            if s.tier >= .busy {
                let line = CGMutablePath()
                line.addLines(between: [P(x: x, y: ys[i]), P(x: x + CGFloat(s.level) * 1.1, y: ys[i])])
                s.stroke(line, 0.9, .systemTeal, alpha: 0.8 * sin(t * .pi))
            } else {
                s.sparkle(x, ys[i], 2.6, .systemTeal, alpha: sin(t * .pi))
            }
        }
        let shake = s.tier == .blazing ? s.wave(3) * 0.45 : s.wave() * 0.5
        s.at(0, shake) {
            let length = [3.4, 5.2, 7.2, 9.4][s.level] + s.wave(3) * 0.8
            s.flame(10.8, 9, length: length, height: [3, 3.8, 4.8, 6][s.level])
            // 날개
            s.cut { s.fill(s.polygon([P(x: 15.6, y: 11), P(x: 9.4, y: 15.4), P(x: 9.6, y: 10.4)])) }
            s.fill(s.polygon([P(x: 15.4, y: 11.4), P(x: 9.4, y: 14.8), P(x: 10.6, y: 10.6)]))
            s.fill(s.polygon([P(x: 15.4, y: 6.6), P(x: 9.4, y: 3.2), P(x: 10.6, y: 7.4)]))
            // 몸통
            s.fill(s.curve([P(x: 10.4, y: 11), P(x: 16, y: 12.4), P(x: 21, y: 11.6), P(x: 25.4, y: 9),
                            P(x: 21, y: 6.4), P(x: 16, y: 5.6), P(x: 10.4, y: 7)], closed: true))
            s.cut {
                s.dot(18.4, 9, 1.35)
                let band = CGMutablePath()
                band.addLines(between: [P(x: 13, y: 5), P(x: 13, y: 13)])
                s.stroke(band, 0.8)
            }
        }
    }

    // MARK: UFO

    private func ufo(_ s: Sketch) {
        let x = 12 + s.wave() * [0.4, 0.8, 1.1, 1.4][s.level]
        let y = 10.2 + s.wave(2) * 0.5
        // 아래로 쏘는 빛. 바쁠수록 넓고, 고리가 빨려 올라간다
        let spread = [2, 3.4, 4.8, 6.4][s.level]
        s.fill(s.polygon([P(x: x - 2, y: y - 2), P(x: x + 2, y: y - 2), P(x: x + spread + 1, y: 0.4), P(x: x - spread - 1, y: 0.4)]),
               .systemGreen, alpha: s.colorful ? 0.45 : 0.28)
        for i in 0..<s.level {
            let t = s.flow(CGFloat(i) / CGFloat(s.level))
            let w = (spread + 1) * (1 - t) + 2 * t
            s.stroke(s.oval(x, 1.2 + t * (y - 4), w * 0.8, 0.6), 0.8, .systemGreen, alpha: 0.9 * sin(t * .pi))
        }
        s.at(x, y, rotate: s.wave() * [3, 5, 8, 11][s.level]) {
            // 유리 덮개와 외계인
            s.fill(s.oval(0, 1.8, 3.9, 4), alpha: 0.4)
            s.fill(s.oval(0, 2.6, 1.7, 1.9), .systemGreen)
            s.cut { s.fill(s.oval(-0.7, 2.9, 0.4, 0.6, rotate: 20)); s.fill(s.oval(0.7, 2.9, 0.4, 0.6, rotate: -20)) }
            s.cut { s.fill(s.oval(0, 0, 9.4, 2.9)) }
            s.fill(s.oval(0, -0.2, 9, 2.4))
            // 돌아가는 불빛
            let lit = Int(s.phase * 5) % 5
            for i in 0..<5 {
                s.cut { s.dot(CGFloat(i - 2) * 3, -0.3 - (i == 2 ? 0.3 : i % 2 == 1 ? 0.15 : 0), i == lit || s.tier == .blazing && (i + lit) % 2 == 0 ? 1 : 0.55) }
            }
        }
        // 별
        for (i, p) in [P(x: 3, y: 14.8), P(x: 21, y: 15), P(x: 21.6, y: 4.6)].prefix(s.level).enumerated() {
            s.sparkle(p.x, p.y, 3 * (0.6 + 0.4 * s.wave(shift: CGFloat(i) * 0.33)), .systemYellow)
        }
    }

    // MARK: 유령

    private func ghost(_ s: Sketch) {
        let y = s.wave() * 0.9
        let lean = [0, -4, -8, -13][s.level] + s.wave(shift: 0.25) * 2
        // 주위를 도는 도깨비불 (얼굴을 가리지 않게 뒤에 그린다)
        for i in 0..<max(0, s.level - 1) {
            let a = (s.phase + CGFloat(i) * 0.5) * 2 * .pi
            s.at(13 + cos(a) * 9.2, 7 + sin(a) * 4.6, rotate: -90) { s.flame(0, 0, length: 4.4, height: 3) }
        }
        // 뒤로 남는 잔상
        for i in stride(from: s.level, to: 0, by: -1) {
            let d = CGFloat(i) * 2.5
            s.at(-d, y - s.wave(shift: CGFloat(i) * 0.12) * 0.5) { sheet(s, lean: lean, color: .systemPurple, alpha: [0, 0.38, 0.22, 0.12][i]) }
        }
        s.at(0, y) {
            s.cut { sheet(s, lean: lean, color: nil, alpha: 1) }
            sheet(s, lean: lean, color: nil, alpha: 1)
            s.at(13.6, 3, rotate: lean) {
                s.cut {
                    s.fill(s.oval(0.4, 7.4, 0.95, 1.35))
                    s.fill(s.oval(3.6, 7.4, 0.95, 1.35))
                    // 바쁘면 입을 벌린다
                    if s.tier >= .busy { s.fill(s.oval(2, 4.3, 0.9, s.tier == .blazing ? 1.4 + abs(s.wave()) * 0.3 : 0.9)) }
                }
            }
        }
    }

    private func sheet(_ s: Sketch, lean: CGFloat, color: NSColor?, alpha: CGFloat) {
        s.at(13.6, 3, rotate: lean) {
            let path = CGMutablePath()
            path.move(to: P(x: -4.8, y: 0.4))
            path.addLine(to: P(x: -4.8, y: 6.8))
            path.addArc(center: P(x: 0.4, y: 6.8), radius: 5.2, startAngle: .pi, endAngle: 0, clockwise: true)
            path.addLine(to: P(x: 5.6, y: 0.4))
            // 너울거리는 밑단
            let step: CGFloat = 10.4 / 6
            for i in 1...6 {
                let x = 5.6 - CGFloat(i) * step
                let low = (i % 2 == 1 ? 1.5 : -0.7) + s.wave(shift: CGFloat(i) * 0.25) * 0.7
                path.addQuadCurve(to: P(x: x, y: i == 6 ? 0.4 : low), control: P(x: x + step / 2, y: i % 2 == 1 ? 1.1 : 0.2))
            }
            path.closeSubpath()
            s.fill(path, color, alpha: alpha)
        }
    }
}

// MARK: 그림 만들기

enum BuddyRenderer {
    private static let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular)

    /// 메뉴 막대에 넣을 그림 한 장.
    /// `colorful`이 아니면 템플릿 이미지라 시스템이 색을 칠한다. 색을 쓰면 그릴 때마다 메뉴 막대의 밝기에 맞는 글자색을 고른다.
    static func image(_ character: BuddyCharacter, frame: Int, tier: BuddyTier, colorful: Bool, text: String? = nil) -> NSImage {
        let art = character.size
        // 숫자 자릿수가 바뀌어도 너비가 그대로이도록 가장 넓은 "100%"에 맞춘다
        let textWidth = text == nil ? 0 : ceil(NSAttributedString(string: "100%", attributes: [.font: font]).size().width) + 3
        let size = NSSize(width: art.width + textWidth, height: art.height)
        let phase = CGFloat(frame) / CGFloat(BuddyPace.frameCount)
        let image = NSImage(size: size, flipped: false) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            // labelColor는 반투명이라 겹친 곳이 비쳐 보인다. 불투명하게 만들어 쓴다
            let ink = colorful ? (NSColor.labelColor.usingColorSpace(.sRGB) ?? .labelColor).withAlphaComponent(1) : .black
            context.saveGState()
            context.clip(to: CGRect(origin: .zero, size: art))
            context.beginTransparencyLayer(auxiliaryInfo: nil)
            character.draw(Sketch(context: context, ink: ink, colorful: colorful, phase: phase, tier: tier))
            context.endTransparencyLayer()
            context.restoreGState()
            if let text {
                let string = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: ink])
                string.draw(at: NSPoint(x: size.width - string.size().width, y: (art.height - string.size().height) / 2))
            }
            return true
        }
        image.isTemplate = !colorful
        if colorful { image.cacheMode = .never }
        image.accessibilityDescription = character.title
        return image
    }
}
