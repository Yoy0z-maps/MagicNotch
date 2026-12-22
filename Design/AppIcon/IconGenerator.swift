// Magic Notch 앱 아이콘 후보를 1024×1024 PNG로 그린다.
//   swiftc -O Design/AppIcon/IconGenerator.swift -o /tmp/icongen && /tmp/icongen Design/AppIcon/candidates
// macOS 아이콘 격자: 1024 캔버스 안에 824×824 둥근 사각형(모서리 185, continuous) + 아래 그림자.
import AppKit
import SwiftUI

// MARK: - 공통 모양

/// 위쪽 모서리가 바깥으로 휘는 노치
struct NotchSilhouette: Shape {
    var flare: CGFloat = 0.06   // 너비 대비 위쪽 휘는 모서리
    var bottom: CGFloat = 0.36  // 높이 대비 아래 모서리

    func path(in r: CGRect) -> Path {
        let t = r.width * flare
        let b = min(r.height * bottom, (r.width - 2 * t) / 2)
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.minX + t, y: r.minY + t), control: CGPoint(x: r.minX + t, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX + t, y: r.maxY - b))
        p.addQuadCurve(to: CGPoint(x: r.minX + t + b, y: r.maxY), control: CGPoint(x: r.minX + t, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX - t - b, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX - t, y: r.maxY - b), control: CGPoint(x: r.maxX - t, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX - t, y: r.minY + t))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.maxX - t, y: r.minY))
        p.closeSubpath()
        return p
    }
}

/// 네 갈래 반짝이 (오목한 별)
struct Sparkle: Shape {
    var pinch: CGFloat = 0.12
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY)
        let pts = [CGPoint(x: r.midX, y: r.minY), CGPoint(x: r.maxX, y: r.midY),
                   CGPoint(x: r.midX, y: r.maxY), CGPoint(x: r.minX, y: r.midY)]
        let k = pinch
        var p = Path()
        p.move(to: pts[0])
        for i in 0..<4 {
            let a = pts[i], b = pts[(i + 1) % 4]
            let control = CGPoint(x: c.x + (a.x + b.x - 2 * c.x) * k, y: c.y + (a.y + b.y - 2 * c.y) * k)
            p.addQuadCurve(to: b, control: control)
        }
        p.closeSubpath()
        return p
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }
}

/// 824×824 둥근 사각형 몸체 + 그림자를 1024 캔버스에 올린다
struct IconCanvas<Body: View>: View {
    @ViewBuilder var content: Body
    var body: some View {
        content
            .frame(width: 824, height: 824)
            .clipShape(RoundedRectangle(cornerRadius: 185, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 185, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 2)
            )
            .shadow(color: .black.opacity(0.30), radius: 20, y: 14)
            .frame(width: 1024, height: 1024)
    }
}

struct GlowSparkle: View {
    var size: CGFloat
    var colors: [Color]
    var glow: Color
    var body: some View {
        ZStack {
            Sparkle().fill(glow).frame(width: size, height: size).blur(radius: size * 0.12)
            Sparkle().fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: size, height: size)
        }
    }
}

// MARK: - 1. 미드나잇: 어두운 화면, 검은 노치 아래에서 빛나는 반짝이

struct Midnight: View {
    var body: some View {
        IconCanvas {
            ZStack {
                RadialGradient(colors: [Color(hex: 0x2B3070), Color(hex: 0x0D1024), .black],
                               center: UnitPoint(x: 0.5, y: 0.42), startRadius: 0, endRadius: 640)
                Circle()
                    .fill(RadialGradient(colors: [Color(hex: 0x8B5CF6, opacity: 0.55), .clear], center: .center, startRadius: 0, endRadius: 260))
                    .frame(width: 560, height: 560)
                    .position(x: 412, y: 470)
                NotchSilhouette()
                    .fill(Color.black)
                    .frame(width: 340, height: 96)
                    .position(x: 412, y: 48)
                NotchSilhouette()
                    .stroke(LinearGradient(colors: [.clear, Color.white.opacity(0.22)], startPoint: .top, endPoint: .bottom), lineWidth: 3)
                    .frame(width: 340, height: 96)
                    .position(x: 412, y: 48)
                GlowSparkle(size: 300, colors: [Color(hex: 0x7DF9FF), Color(hex: 0xA78BFA), Color(hex: 0xF472B6)], glow: Color(hex: 0xA78BFA))
                    .position(x: 412, y: 470)
                GlowSparkle(size: 92, colors: [.white, Color(hex: 0xC4B5FD)], glow: Color(hex: 0xC4B5FD))
                    .position(x: 600, y: 300)
                GlowSparkle(size: 56, colors: [.white, Color(hex: 0x7DF9FF)], glow: Color(hex: 0x7DF9FF))
                    .position(x: 250, y: 640)
            }
        }
    }
}

// MARK: - 2. 리퀴드 글래스: 색 번진 배경 위 유리 아일랜드

struct LiquidGlass: View {
    var body: some View {
        IconCanvas {
            ZStack {
                LinearGradient(colors: [Color(hex: 0x3B82F6), Color(hex: 0x7C3AED)], startPoint: .topLeading, endPoint: .bottomTrailing)
                Circle().fill(Color(hex: 0xF472B6)).frame(width: 520).position(x: 660, y: 640).blur(radius: 90)
                Circle().fill(Color(hex: 0x22D3EE)).frame(width: 420).position(x: 150, y: 180).blur(radius: 90)
                Circle().fill(Color(hex: 0xFDBA74)).frame(width: 300).position(x: 180, y: 720).blur(radius: 80)
                // 유리 아일랜드
                ZStack {
                    Capsule().fill(Color.white.opacity(0.20))
                    Capsule().fill(LinearGradient(colors: [Color.white.opacity(0.45), .clear], startPoint: .top, endPoint: .center))
                    Capsule().strokeBorder(LinearGradient(colors: [Color.white.opacity(0.95), Color.white.opacity(0.15), Color.white.opacity(0.55)],
                                                          startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 5)
                    HStack(spacing: 0) {
                        Sparkle().fill(Color.white).frame(width: 96, height: 96)
                            .shadow(color: .white.opacity(0.8), radius: 12)
                        Spacer()
                        HStack(alignment: .center, spacing: 14) {
                            ForEach([46.0, 86.0, 62.0, 100.0, 54.0], id: \.self) { h in
                                Capsule().fill(Color.white).frame(width: 16, height: h)
                            }
                        }
                    }
                    .padding(.horizontal, 64)
                }
                .frame(width: 600, height: 210)
                .shadow(color: .black.opacity(0.18), radius: 24, y: 16)
                .position(x: 412, y: 412)
            }
        }
    }
}

// MARK: - 3. 아일랜드 글로: 검은 바탕, 무지개 빛 테두리의 아일랜드

struct IslandGlow: View {
    let rainbow: [Color] = [0x60A5FA, 0xA78BFA, 0xF472B6, 0xFB923C, 0xFACC15, 0x34D399, 0x60A5FA].map { Color(hex: $0) }
    var body: some View {
        IconCanvas {
            ZStack {
                LinearGradient(colors: [Color(hex: 0x1F1F26), Color(hex: 0x060608)], startPoint: .top, endPoint: .bottom)
                Group {
                    Capsule().stroke(AngularGradient(colors: rainbow, center: .center), lineWidth: 40).blur(radius: 34).opacity(0.9)
                    Capsule().fill(Color.black)
                    Capsule().strokeBorder(AngularGradient(colors: rainbow, center: .center), lineWidth: 8)
                    HStack {
                        Sparkle().fill(LinearGradient(colors: [.white, Color(hex: 0xC4B5FD)], startPoint: .top, endPoint: .bottom))
                            .frame(width: 88, height: 88)
                        Spacer()
                        Circle().fill(Color(hex: 0x34D399)).frame(width: 30, height: 30)
                            .shadow(color: Color(hex: 0x34D399), radius: 10)
                    }
                    .padding(.horizontal, 62)
                }
                .frame(width: 560, height: 180)
                .position(x: 412, y: 412)
            }
        }
    }
}

// MARK: - 4. 마법봉: 노치에서 쏟아지는 반짝이

struct MagicWand: View {
    var body: some View {
        IconCanvas {
            ZStack {
                LinearGradient(colors: [Color(hex: 0x312E81), Color(hex: 0x9333EA), Color(hex: 0xFB923C)],
                               startPoint: .top, endPoint: .bottom)
                NotchSilhouette()
                    .fill(Color.black)
                    .frame(width: 360, height: 104)
                    .position(x: 412, y: 52)
                // 노치에서 아래로 흐르는 빛줄기
                Path { p in
                    p.move(to: CGPoint(x: 412, y: 104))
                    p.addCurve(to: CGPoint(x: 560, y: 560), control1: CGPoint(x: 420, y: 260), control2: CGPoint(x: 600, y: 360))
                }
                .stroke(LinearGradient(colors: [Color.white.opacity(0.0), Color.white.opacity(0.7)], startPoint: .top, endPoint: .bottom),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .blur(radius: 3)
                GlowSparkle(size: 280, colors: [.white, Color(hex: 0xFDE68A)], glow: Color(hex: 0xFDE68A))
                    .position(x: 560, y: 560)
                GlowSparkle(size: 120, colors: [.white, Color(hex: 0xF5D0FE)], glow: .white)
                    .position(x: 330, y: 380)
                GlowSparkle(size: 70, colors: [.white, .white], glow: .white)
                    .position(x: 640, y: 250)
                GlowSparkle(size: 54, colors: [.white, .white], glow: .white)
                    .position(x: 270, y: 640)
                ForEach(Array([(480, 230), (360, 520), (690, 420), (200, 470)].enumerated()), id: \.offset) { _, point in
                    Circle().fill(Color.white).frame(width: 16, height: 16)
                        .shadow(color: .white, radius: 8)
                        .position(x: CGFloat(point.0), y: CGFloat(point.1))
                }
            }
        }
    }
}

// MARK: - 5. 맥북: 알루미늄 바탕에 노치 있는 화면과 오로라

struct MacBookScreen: View {
    var body: some View {
        IconCanvas {
            ZStack {
                LinearGradient(colors: [Color(hex: 0xF6F7FA), Color(hex: 0xC8CDD8)], startPoint: .top, endPoint: .bottom)
                // 화면 테두리
                RoundedRectangle(cornerRadius: 58, style: .continuous)
                    .fill(Color(hex: 0x111114))
                    .frame(width: 660, height: 470)
                    .shadow(color: .black.opacity(0.25), radius: 20, y: 12)
                    .position(x: 412, y: 380)
                // 배경화면
                ZStack {
                    LinearGradient(colors: [Color(hex: 0x0F172A), Color(hex: 0x312E81)], startPoint: .top, endPoint: .bottom)
                    Ellipse().fill(Color(hex: 0x22D3EE)).frame(width: 420, height: 160).rotationEffect(.degrees(-12))
                        .position(x: 230, y: 300).blur(radius: 60)
                    Ellipse().fill(Color(hex: 0xD946EF)).frame(width: 420, height: 170).rotationEffect(.degrees(10))
                        .position(x: 430, y: 330).blur(radius: 70)
                    NotchSilhouette(flare: 0.08, bottom: 0.4)
                        .fill(Color(hex: 0x111114))
                        .frame(width: 190, height: 46)
                        .position(x: 312, y: 23)
                    GlowSparkle(size: 120, colors: [.white, Color(hex: 0xA5F3FC)], glow: Color(hex: 0xA5F3FC))
                        .position(x: 312, y: 170)
                }
                .frame(width: 624, height: 434)
                .clipShape(RoundedRectangle(cornerRadius: 40, style: .continuous))
                .position(x: 412, y: 380)
                // 받침
                UnevenRoundedRectangle(topLeadingRadius: 6, bottomLeadingRadius: 30, bottomTrailingRadius: 30, topTrailingRadius: 6, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0xE5E7EB), Color(hex: 0x9CA3AF)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 740, height: 44)
                    .shadow(color: .black.opacity(0.2), radius: 10, y: 6)
                    .position(x: 412, y: 640)
            }
        }
    }
}


// MARK: - 1·2 섞은 안: 미드나잇의 노치·반짝이 + 리퀴드 글래스의 색감·유리

/// 몸체 좌표(824×824)의 배경을 흐리게 깔고 모양대로 잘라 '젖빛 유리'처럼 보이게 한다
struct Frosted<BG: View>: View {
    let path: Path
    var tint: Double = 0.14
    @ViewBuilder var background: BG

    var body: some View {
        ZStack {
            background.blur(radius: 34)
            Color.white.opacity(tint)
            LinearGradient(colors: [Color.white.opacity(0.32), .clear], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.45))
        }
        .frame(width: 824, height: 824)
        .mask(path)
        .overlay(
            path.stroke(LinearGradient(colors: [Color.white.opacity(0.85), Color.white.opacity(0.12), Color.white.opacity(0.5)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 4)
        )
        .shadow(color: .black.opacity(0.28), radius: 26, y: 18)
    }
}

/// 어두운 밤하늘 + 리퀴드 글래스의 색 번짐
struct MidnightAuroraBG: View {
    var body: some View {
        ZStack {
            RadialGradient(colors: [Color(hex: 0x262B66), Color(hex: 0x0C0F22), .black],
                           center: UnitPoint(x: 0.5, y: 0.4), startRadius: 0, endRadius: 640)
            Circle().fill(Color(hex: 0x22D3EE).opacity(0.55)).frame(width: 380).position(x: 150, y: 560).blur(radius: 90)
            Circle().fill(Color(hex: 0xF472B6).opacity(0.55)).frame(width: 420).position(x: 690, y: 640).blur(radius: 95)
            Circle().fill(Color(hex: 0x8B5CF6).opacity(0.6)).frame(width: 480).position(x: 412, y: 330).blur(radius: 100)
        }
        .frame(width: 824, height: 824)
    }
}

/// 후보 2의 밝은 색 배경
struct BrightGlassBG: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x3B82F6), Color(hex: 0x7C3AED)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(Color(hex: 0xF472B6)).frame(width: 520).position(x: 660, y: 640).blur(radius: 90)
            Circle().fill(Color(hex: 0x22D3EE)).frame(width: 420).position(x: 150, y: 180).blur(radius: 90)
            Circle().fill(Color(hex: 0xFDBA74)).frame(width: 300).position(x: 180, y: 720).blur(radius: 80)
        }
        .frame(width: 824, height: 824)
    }
}

struct EqualizerGlyph: View {
    var heights: [CGFloat] = [46, 86, 62, 100, 54]
    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            ForEach(Array(heights.enumerated()), id: \.offset) { _, h in
                Capsule().fill(Color.white).frame(width: 16, height: h)
            }
        }
    }
}

let sparkleColors = [Color(hex: 0x7DF9FF), Color(hex: 0xA78BFA), Color(hex: 0xF472B6)]

struct HardwareNotch: View {
    var width: CGFloat = 340
    var height: CGFloat = 96
    var body: some View {
        NotchSilhouette()
            .fill(Color.black)
            .frame(width: width, height: height)
            .position(x: 412, y: height / 2)
    }
}

/// 6. 미드나잇 글래스: 어두운 바탕, 노치 아래 유리 아일랜드
struct MixMidnightIsland: View {
    var body: some View {
        IconCanvas {
            ZStack {
                MidnightAuroraBG()
                Frosted(path: Capsule().path(in: CGRect(x: 112, y: 300, width: 600, height: 206))) { MidnightAuroraBG() }
                HStack {
                    GlowSparkle(size: 120, colors: sparkleColors, glow: Color(hex: 0xA78BFA))
                    Spacer()
                    EqualizerGlyph()
                }
                .frame(width: 470)
                .position(x: 412, y: 403)
                HardwareNotch()
                GlowSparkle(size: 60, colors: [.white, Color(hex: 0xC4B5FD)], glow: Color(hex: 0xC4B5FD))
                    .position(x: 640, y: 620)
                GlowSparkle(size: 40, colors: [.white, Color(hex: 0x7DF9FF)], glow: Color(hex: 0x7DF9FF))
                    .position(x: 210, y: 680)
            }
        }
    }
}

/// 7. 펼친 노치: 노치가 유리 패널로 펼쳐지고 그 안에 반짝이 (앱 동작 그대로)
struct MixExpandedNotchDark: View {
    var body: some View {
        IconCanvas {
            ZStack {
                MidnightAuroraBG()
                Frosted(path: NotchSilhouette(flare: 0.05, bottom: 0.2).path(in: CGRect(x: 142, y: 0, width: 540, height: 480))) {
                    MidnightAuroraBG()
                }
                HardwareNotch(width: 250, height: 74)
                GlowSparkle(size: 230, colors: sparkleColors, glow: Color(hex: 0xA78BFA))
                    .position(x: 412, y: 280)
                GlowSparkle(size: 64, colors: [.white, Color(hex: 0xC4B5FD)], glow: .white)
                    .position(x: 580, y: 170)
                GlowSparkle(size: 48, colors: [.white, Color(hex: 0x7DF9FF)], glow: Color(hex: 0x7DF9FF))
                    .position(x: 250, y: 380)
            }
        }
    }
}

/// 8. 밝은 노치: 후보 2의 색 배경 + 검은 노치 + 빛나는 반짝이
struct MixBrightNotch: View {
    var body: some View {
        IconCanvas {
            ZStack {
                BrightGlassBG()
                HardwareNotch()
                Frosted(path: Circle().path(in: CGRect(x: 222, y: 280, width: 380, height: 380)), tint: 0.16) { BrightGlassBG() }
                GlowSparkle(size: 220, colors: [.white, Color(hex: 0xE9D5FF)], glow: .white)
                    .position(x: 412, y: 470)
                GlowSparkle(size: 70, colors: [.white, .white], glow: .white)
                    .position(x: 650, y: 250)
                GlowSparkle(size: 44, colors: [.white, .white], glow: .white)
                    .position(x: 190, y: 360)
            }
        }
    }
}

/// 9. 펼친 노치(밝은): 색 배경에서 노치가 유리 패널로 펼쳐지고, 반짝이와 재생 막대
struct MixExpandedNotchBright: View {
    var body: some View {
        IconCanvas {
            ZStack {
                BrightGlassBG()
                Frosted(path: NotchSilhouette(flare: 0.05, bottom: 0.22).path(in: CGRect(x: 142, y: 0, width: 540, height: 440)), tint: 0.16) {
                    BrightGlassBG()
                }
                HardwareNotch(width: 250, height: 74)
                HStack {
                    Sparkle().fill(Color.white).frame(width: 130, height: 130)
                        .shadow(color: .white.opacity(0.9), radius: 16)
                    Spacer()
                    EqualizerGlyph(heights: [56, 104, 74, 120, 64])
                }
                .frame(width: 400)
                .position(x: 412, y: 270)
            }
        }
    }
}


// MARK: - 노치를 톡 건드리는 마법봉 (심플, 선만)

/// 마법봉 외곽선: 직사각형 테두리(모서리 둥글기 조절) + 끝부분을 나누는 선 하나. 안은 비어 있다.
struct WandOutlineShape: Shape {
    var capLength: CGFloat
    var cornerRadius: CGFloat = 0
    func path(in r: CGRect) -> Path {
        var p = cornerRadius > 0 ? Path(roundedRect: r, cornerRadius: cornerRadius, style: .continuous) : Path(r)
        p.move(to: CGPoint(x: r.maxX - capLength, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - capLength, y: r.maxY))
        return p
    }
}

/// from(손잡이 끝) → to(봉 끝)
struct WandOutline: View {
    var from: CGPoint
    var to: CGPoint
    var line: [Color]           // 손잡이 → 끝 방향 그라데이션
    var thickness: CGFloat = 72
    var lineWidth: CGFloat = 22
    var capLength: CGFloat = 104
    var cornerRadius: CGFloat = 0
    var glow: Color = .clear

    var body: some View {
        let dx = to.x - from.x, dy = to.y - from.y
        let rounded = cornerRadius > 0
        WandOutlineShape(capLength: capLength, cornerRadius: cornerRadius)
            .stroke(LinearGradient(colors: line, startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: rounded ? .round : .square, lineJoin: rounded ? .round : .miter))
            .frame(width: hypot(dx, dy), height: thickness)
            .rotationEffect(.radians(atan2(dy, dx)))
            .position(x: (from.x + to.x) / 2, y: (from.y + to.y) / 2)
            .shadow(color: glow, radius: 18)
    }
}

/// 공통 배치: 위 가운데 노치, 왼쪽 아래에서 올라온 봉 끝의 반짝이가 노치 아래 가장자리에 닿는다.
/// 노치를 맨 위에 그려서 어떤 요소도 노치를 가리지 않는다.
struct WandTouch: View {
    var background: AnyView
    var notchGlow: Color
    var line: [Color]
    var lineGlow: Color = .clear
    var sparkle: [Color]
    var sparkleGlow: Color
    var rainbowNotch = false
    /// true면 무지개를 선 없이 번지는 빛으로만 그린다
    var rainbowSoft = false
    var wandCorner: CGFloat = 0

    static let notchSize = CGSize(width: 340, height: 104)
    static let sparkleSize: CGFloat = 132
    /// 반짝이 위 꼭짓점이 노치 아래 가장자리(y=104) 바로 밑에 오도록
    static let sparkleCenter = CGPoint(x: 476, y: 104 + sparkleSize / 2 + 8)
    static let base = CGPoint(x: 258, y: 700)
    /// 봉 끝은 반짝이에서 떨어뜨린다 (반짝이 반지름 + 여백)
    static var tip: CGPoint {
        let dx = sparkleCenter.x - base.x, dy = sparkleCenter.y - base.y
        let length = hypot(dx, dy)
        let gap: CGFloat = sparkleSize / 2 + 64
        return CGPoint(x: sparkleCenter.x - dx / length * gap, y: sparkleCenter.y - dy / length * gap)
    }

    let rainbow: [Color] = [0x60A5FA, 0xA78BFA, 0xF472B6, 0xFB923C, 0xFACC15, 0x34D399, 0x60A5FA].map { Color(hex: $0) }

    private func rainbowGlow(lineWidth: CGFloat, blur: CGFloat, opacity: Double) -> some View {
        NotchSilhouette()
            .stroke(AngularGradient(colors: rainbow, center: .center), lineWidth: lineWidth)
            .frame(width: Self.notchSize.width, height: Self.notchSize.height)
            .position(x: 412, y: Self.notchSize.height / 2)
            .blur(radius: blur)
            .opacity(opacity)
    }

    private var notch: some View {
        NotchSilhouette()
            .frame(width: Self.notchSize.width, height: Self.notchSize.height)
            .position(x: 412, y: Self.notchSize.height / 2)
    }

    var body: some View {
        IconCanvas {
            ZStack {
                background
                // 닿은 자리에서 번지는 빛 (노치 뒤)
                Ellipse().fill(notchGlow).frame(width: 320, height: 160)
                    .position(x: Self.sparkleCenter.x - 20, y: Self.notchSize.height)
                    .blur(radius: 48)
                if rainbowNotch && rainbowSoft {
                    // 노치 가장자리에서 바깥으로 번지는 빛: 넓고 흐린 층 + 가장자리 가까이 조금 진한 층 (선은 없음)
                    rainbowGlow(lineWidth: 90, blur: 52, opacity: 0.7)
                    rainbowGlow(lineWidth: 44, blur: 24, opacity: 0.85)
                    rainbowGlow(lineWidth: 18, blur: 10, opacity: 0.8)
                } else if rainbowNotch {
                    rainbowGlow(lineWidth: 26, blur: 22, opacity: 1)
                    NotchSilhouette()
                        .stroke(AngularGradient(colors: rainbow, center: .center), lineWidth: 10)
                        .frame(width: Self.notchSize.width, height: Self.notchSize.height)
                        .position(x: 412, y: Self.notchSize.height / 2)
                }
                WandOutline(from: Self.base, to: Self.tip, line: line, cornerRadius: wandCorner, glow: lineGlow)
                GlowSparkle(size: Self.sparkleSize, colors: sparkle, glow: sparkleGlow)
                    .position(Self.sparkleCenter)
                GlowSparkle(size: 54, colors: sparkle, glow: sparkleGlow)
                    .position(x: 626, y: 250)
                GlowSparkle(size: 34, colors: sparkle, glow: sparkleGlow)
                    .position(x: 318, y: 236)
                notch.foregroundStyle(Color.black)
            }
        }
        // 노치는 아이콘 테두리선보다도 위에 그린다 (1024 캔버스 좌표, 몸체는 (100,100)에서 시작)
        .overlay(
            NotchSilhouette()
                .fill(Color.black)
                .frame(width: Self.notchSize.width, height: Self.notchSize.height)
                .position(x: 512, y: 100 + Self.notchSize.height / 2)
        )
    }
}

struct DarkNightBG: View {
    var body: some View {
        RadialGradient(colors: [Color(hex: 0x2B3070), Color(hex: 0x0D1024), .black],
                       center: UnitPoint(x: 0.45, y: 0.35), startRadius: 0, endRadius: 680)
            .frame(width: 824, height: 824)
    }
}

struct LightBG: View {
    var body: some View {
        LinearGradient(colors: [.white, Color(hex: 0xE3E5EC)], startPoint: .top, endPoint: .bottom)
            .frame(width: 824, height: 824)
    }
}

@MainActor
let wandCandidates: [Candidate] = [
    Candidate(file: "10-wand-midnight", title: "10 · 마법봉 · 미드나잇", view: AnyView(WandTouch(
        background: AnyView(DarkNightBG()), notchGlow: Color(hex: 0x8B5CF6, opacity: 0.9),
        line: [Color.white, Color(hex: 0xC4B5FD)], lineGlow: Color(hex: 0xA78BFA, opacity: 0.5),
        sparkle: sparkleColors, sparkleGlow: Color(hex: 0xA78BFA)))),
    Candidate(file: "11-wand-glass", title: "11 · 마법봉 · 글래스", view: AnyView(WandTouch(
        background: AnyView(BrightGlassBG()), notchGlow: Color.white.opacity(0.7),
        line: [Color.white, Color.white], lineGlow: Color.white.opacity(0.35),
        sparkle: [.white, Color(hex: 0xFDF4FF)], sparkleGlow: .white))),
    Candidate(file: "12-wand-light", title: "12 · 마법봉 · 화이트", view: AnyView(WandTouch(
        background: AnyView(LightBG()), notchGlow: Color(hex: 0xC4B5FD, opacity: 0.9),
        line: [Color(hex: 0x1C1C22), Color(hex: 0x1C1C22)],
        sparkle: sparkleColors, sparkleGlow: Color(hex: 0xA78BFA)))),
    Candidate(file: "13-wand-rainbow", title: "13 · 마법봉 · 무지개 노치", view: AnyView(WandTouch(
        background: AnyView(LinearGradient(colors: [Color(hex: 0x1F1F26), Color(hex: 0x060608)], startPoint: .top, endPoint: .bottom).frame(width: 824, height: 824)),
        notchGlow: Color(hex: 0xF472B6, opacity: 0.5),
        line: [Color.white, Color(hex: 0xFDE68A)], lineGlow: Color(hex: 0xFDE68A, opacity: 0.35),
        sparkle: [.white, Color(hex: 0xFDE68A)], sparkleGlow: Color(hex: 0xFDE68A),
        rainbowNotch: true))),
]

// MARK: - 출력

@MainActor
func png(_ view: some View, size: CGSize, to url: URL) {
    let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
    renderer.scale = 1
    guard let cg = renderer.cgImage else { print("render failed: \(url.lastPathComponent)"); return }
    let rep = NSBitmapImageRep(cgImage: cg)
    try? rep.representation(using: .png, properties: [:])?.write(to: url)
    print("→ \(url.path)")
}

struct Candidate {
    let file: String
    let title: String
    let view: AnyView
}

@MainActor
let candidates: [Candidate] = [
    Candidate(file: "1-midnight", title: "1 · 미드나잇", view: AnyView(Midnight())),
    Candidate(file: "2-liquid-glass", title: "2 · 리퀴드 글래스", view: AnyView(LiquidGlass())),
    Candidate(file: "3-island-glow", title: "3 · 아일랜드 글로", view: AnyView(IslandGlow())),
    Candidate(file: "4-magic-wand", title: "4 · 마법봉", view: AnyView(MagicWand())),
    Candidate(file: "5-macbook", title: "5 · 맥북", view: AnyView(MacBookScreen())),
]

/// 1·2를 섞은 안
@MainActor
let mixCandidates: [Candidate] = [
    Candidate(file: "6-midnight-island", title: "6 · 미드나잇 아일랜드", view: AnyView(MixMidnightIsland())),
    Candidate(file: "7-expanded-notch-dark", title: "7 · 펼친 노치 (어둠)", view: AnyView(MixExpandedNotchDark())),
    Candidate(file: "8-bright-notch", title: "8 · 밝은 노치", view: AnyView(MixBrightNotch())),
    Candidate(file: "9-expanded-notch-bright", title: "9 · 펼친 노치 (밝음)", view: AnyView(MixExpandedNotchBright())),
]

/// 한눈에 비교: 큰 크기 + Dock(64)·메뉴/Finder(32)·16 크기, 어두운·밝은 바탕
struct ContactSheet: View {
    let images: [(String, NSImage)]
    var body: some View {
        VStack(spacing: 0) {
            row(dark: true)
            row(dark: false)
        }
    }

    private func row(dark: Bool) -> some View {
        HStack(alignment: .top, spacing: 36) {
            ForEach(images, id: \.0) { title, image in
                VStack(spacing: 14) {
                    Image(nsImage: image).resizable().interpolation(.high).frame(width: 240, height: 240)
                    HStack(alignment: .bottom, spacing: 18) {
                        Image(nsImage: image).resizable().interpolation(.high).frame(width: 64, height: 64)
                        Image(nsImage: image).resizable().interpolation(.high).frame(width: 32, height: 32)
                        Image(nsImage: image).resizable().interpolation(.high).frame(width: 16, height: 16)
                    }
                    Text(title)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(dark ? Color.white : Color.black)
                }
            }
        }
        .padding(40)
        .frame(maxWidth: .infinity)
        .background(dark ? Color(hex: 0x1E1E22) : Color(hex: 0xECECF0))
    }
}

@MainActor
func renderSet(_ set: [Candidate], into output: URL, sheet: String) {
    var rendered: [(String, NSImage)] = []
    for candidate in set {
        let url = output.appending(path: "\(candidate.file).png")
        png(candidate.view, size: CGSize(width: 1024, height: 1024), to: url)
        if let image = NSImage(contentsOf: url) { rendered.append((candidate.title, image)) }
    }
    let width = CGFloat(rendered.count) * 276 + 80
    png(ContactSheet(images: rendered), size: CGSize(width: max(width, 900), height: 900),
        to: output.deletingLastPathComponent().appending(path: sheet))
}

MainActor.assumeIsolated {
    let output = URL(filePath: CommandLine.arguments.dropFirst().first ?? "candidates", directoryHint: .isDirectory)
    try? FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
    renderSet(candidates, into: output, sheet: "contact-sheet.png")
    renderSet(mixCandidates, into: output, sheet: "contact-sheet-mix.png")
    renderSet(wandCandidates, into: output, sheet: "contact-sheet-wand.png")
    // 10 + 13의 무지개 노치 + 살짝 둥근 봉
    let pick = Candidate(file: "14-wand-midnight-rainbow", title: "14 · 미드나잇 + 무지개 노치", view: AnyView(WandTouch(
        background: AnyView(DarkNightBG()), notchGlow: Color(hex: 0x8B5CF6, opacity: 0.9),
        line: [Color.white, Color(hex: 0xC4B5FD)], lineGlow: Color(hex: 0xA78BFA, opacity: 0.5),
        sparkle: sparkleColors, sparkleGlow: Color(hex: 0xA78BFA),
        rainbowNotch: true, rainbowSoft: true, wandCorner: 18)))
    renderSet([wandCandidates[0], wandCandidates[3], pick], into: output, sheet: "contact-sheet-14.png")
}
