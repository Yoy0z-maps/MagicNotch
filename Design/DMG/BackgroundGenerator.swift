// DMG 창 배경 만들기
//   swiftc -O Design/DMG/BackgroundGenerator.swift -o /tmp/dmgbg && /tmp/dmgbg Design/DMG
// → background.png(1x), background@2x.png, preview-dark.png·preview-light.png(Finder 모습 흉내)
// background.tiff(1x+2x)는 make-background.sh가 tiffutil로 합친다.
//
// 앱 아이콘(14번)과 같은 색: 어두운 남색 바탕, 위 가운데 검은 노치와 부드러운 무지개 빛,
// 왼쪽 앱 → 오른쪽 응용 프로그램 화살표.
// Finder는 아이콘 이름을 밝은 모드에서 검정, 어두운 모드에서 흰색으로 쓴다. 이름 자리에는
// 두 색 모두 읽히는 중간 밝기의 반투명 띠를 깔아 둔다 (흰 글자·검은 글자 대비 모두 약 4.5:1).
import AppKit
import SwiftUI

enum Layout {
    static let size = CGSize(width: 640, height: 420)
    static let app = CGPoint(x: 160, y: 205)        // dmgbuild 설정의 아이콘 위치와 같아야 한다
    static let applications = CGPoint(x: 480, y: 205)
    static let iconSize: CGFloat = 112
    static let labelY: CGFloat = 275                 // Finder가 아이콘 이름을 그리는 줄의 가운데
    static let notch = CGSize(width: 196, height: 34)
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }
}

/// 앱 아이콘과 같은 노치 모양
struct NotchSilhouette: Shape {
    var flare: CGFloat = 0.06
    var bottom: CGFloat = 0.36
    func path(in r: CGRect) -> Path {
        let t = r.height * 0.32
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

struct Sparkle: Shape {
    var pinch: CGFloat = 0.12
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY)
        let pts = [CGPoint(x: r.midX, y: r.minY), CGPoint(x: r.maxX, y: r.midY),
                   CGPoint(x: r.midX, y: r.maxY), CGPoint(x: r.minX, y: r.midY)]
        var p = Path()
        p.move(to: pts[0])
        for i in 0..<4 {
            let a = pts[i], b = pts[(i + 1) % 4]
            p.addQuadCurve(to: b, control: CGPoint(x: c.x + (a.x + b.x - 2 * c.x) * pinch, y: c.y + (a.y + b.y - 2 * c.y) * pinch))
        }
        p.closeSubpath()
        return p
    }
}

struct Arrow: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.midY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        p.move(to: CGPoint(x: r.maxX - 13, y: r.midY - 12))
        p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        p.addLine(to: CGPoint(x: r.maxX - 13, y: r.midY + 12))
        return p
    }
}

let rainbow: [Color] = [0x60A5FA, 0xA78BFA, 0xF472B6, 0xFB923C, 0xFACC15, 0x34D399, 0x60A5FA].map { Color(hex: $0) }
let sparkle: [Color] = [0x7DF9FF, 0xA78BFA, 0xF472B6].map { Color(hex: $0) }

struct Background: View {
    var body: some View {
        let notchFrame = CGRect(x: (Layout.size.width - Layout.notch.width) / 2, y: 0,
                                width: Layout.notch.width, height: Layout.notch.height)
        ZStack {
            // 앱 아이콘의 밤하늘
            RadialGradient(colors: [Color(hex: 0x2B3070), Color(hex: 0x0D1024), Color(hex: 0x05060D)],
                           center: UnitPoint(x: 0.5, y: 0.05), startRadius: 0, endRadius: 560)
            Ellipse().fill(Color(hex: 0x22D3EE, opacity: 0.16)).frame(width: 420, height: 260)
                .position(x: 70, y: 430).blur(radius: 70)
            Ellipse().fill(Color(hex: 0xF472B6, opacity: 0.14)).frame(width: 420, height: 260)
                .position(x: 590, y: 440).blur(radius: 70)

            // 노치 둘레에서 번지는 무지개 빛 (선 없이)
            ForEach([(26.0, 18.0, 0.75), (13.0, 8.0, 0.85), (6.0, 3.5, 0.8)], id: \.0) { width, blur, opacity in
                NotchSilhouette()
                    .stroke(AngularGradient(colors: rainbow, center: .center), lineWidth: width)
                    .frame(width: notchFrame.width, height: notchFrame.height)
                    .position(x: notchFrame.midX, y: notchFrame.midY)
                    .blur(radius: blur).opacity(opacity)
            }

            // 앱 → 응용 프로그램 화살표 + 반짝이
            let arrowStart = Layout.app.x + Layout.iconSize / 2 + 22
            let arrowEnd = Layout.applications.x - Layout.iconSize / 2 - 22
            Arrow()
                .stroke(LinearGradient(colors: sparkle, startPoint: .leading, endPoint: .trailing),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                .frame(width: arrowEnd - arrowStart, height: 28)
                .position(x: (arrowStart + arrowEnd) / 2, y: Layout.app.y)
                .shadow(color: Color(hex: 0xA78BFA, opacity: 0.8), radius: 8)
            Sparkle().fill(LinearGradient(colors: sparkle, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 22, height: 22).position(x: 320, y: Layout.app.y - 34)
                .shadow(color: Color(hex: 0xA78BFA), radius: 6)
            Sparkle().fill(Color.white.opacity(0.85)).frame(width: 10, height: 10).position(x: 300, y: Layout.app.y - 50)

            // 아이콘 이름 자리의 띠 (Finder가 그 위에 이름을 쓴다)
            ForEach([Layout.app.x, Layout.applications.x], id: \.self) { x in
                Capsule().fill(Color.white.opacity(0.40))
                    .frame(width: 136, height: 24)
                    .position(x: x, y: Layout.labelY)
            }

            // 안내 문구
            Text("Drag Magic Notch into Applications")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.62))
                .position(x: Layout.size.width / 2, y: 362)

            NotchSilhouette().fill(Color.black)
                .frame(width: notchFrame.width, height: notchFrame.height)
                .position(x: notchFrame.midX, y: notchFrame.midY)
        }
        .frame(width: Layout.size.width, height: Layout.size.height)
        .clipped()
    }
}

/// Finder 창에 아이콘과 이름이 올라간 모습 흉내 (확인용, 배포에는 안 씀)
struct Preview: View {
    let labelColor: Color
    let appIcon: NSImage
    let folderIcon: NSImage
    var body: some View {
        ZStack {
            Background()
            ForEach([(Layout.app, appIcon, "Magic Notch"), (Layout.applications, folderIcon, "Applications")], id: \.2) { point, icon, name in
                Image(nsImage: icon).resizable().frame(width: Layout.iconSize, height: Layout.iconSize).position(point)
                Text(name).font(.system(size: 13)).foregroundStyle(labelColor).position(x: point.x, y: Layout.labelY)
            }
        }
        .frame(width: Layout.size.width, height: Layout.size.height)
    }
}

@MainActor
func png(_ view: some View, scale: CGFloat, to url: URL) {
    let renderer = ImageRenderer(content: view.environment(\.colorScheme, .dark))
    renderer.scale = scale
    guard let cg = renderer.cgImage else { print("render failed: \(url.lastPathComponent)"); return }
    try? NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])?.write(to: url)
    print("→ \(url.path)")
}

MainActor.assumeIsolated {
    let out = URL(filePath: CommandLine.arguments.dropFirst().first ?? ".", directoryHint: .isDirectory)
    png(Background(), scale: 1, to: out.appending(path: "background.png"))
    png(Background(), scale: 2, to: out.appending(path: "background@2x.png"))
    let root = out.deletingLastPathComponent().deletingLastPathComponent()
    let appIcon = NSImage(contentsOf: root.appending(path: "Resources/AppIcon.icns")) ?? NSImage()
    let folder = NSWorkspace.shared.icon(forFile: "/Applications")
    png(Preview(labelColor: .white, appIcon: appIcon, folderIcon: folder), scale: 1, to: out.appending(path: "preview-dark.png"))
    png(Preview(labelColor: .black, appIcon: appIcon, folderIcon: folder), scale: 1, to: out.appending(path: "preview-light.png"))
}
