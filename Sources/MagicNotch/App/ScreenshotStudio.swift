#if DEBUG
import AppKit
import SwiftUI

/// `MagicNotch --screenshots <폴더>`: README용 스크린샷.
/// 바탕화면·메뉴 막대 위에 실제 노치 화면을 예시 데이터로 그려 2배 해상도 JPEG로 저장한다.
/// (부드러운 바탕 그라데이션은 PNG로 잘 압축되지 않아 JPEG가 5배 이상 작다)
/// 실제 클립보드 기록·키체인은 쓰지 않는다.
@MainActor
enum ScreenshotStudio {
    static func run(outputDirectory: URL) {
        NSApplication.shared.setActivationPolicy(.prohibited)
        try? FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
        let (services, sandbox) = Snapshotter.makeServices()
        defer { try? FileManager.default.removeItem(at: sandbox) }

        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        func geometry(_ preset: NotchSizePreset, island: Bool = false) -> NotchGeometry {
            NotchGeometry(hasNotch: !island, collapsedSize: CGSize(width: island ? 190 : 185, height: 32),
                          topOffset: island ? 6 : 0, expandedSize: preset.expandedSize, screenFrame: screen)
        }
        func model(_ preset: NotchSizePreset = .max, island: Bool = false, state: NotchViewModel.State,
                   tab: NotchTab = .home, configure: (NotchViewModel) -> Void = { _ in }) -> NotchViewModel {
            services.settings.sizePreset = preset
            let model = NotchViewModel(geometry: geometry(preset, island: island), services: services)
            model.state = state
            model.tab = tab
            configure(model)
            return model
        }
        func save(_ name: String, size: CGSize, _ view: some View) {
            render(view, size: size, to: outputDirectory.appending(path: "\(name).jpg"))
        }

        let wide = CGSize(width: 1200, height: 400)

        Snapshotter.playSample(services, playing: true)
        save("home", size: wide, Desktop(size: wide) { NotchStage(model: model(state: .expanded)) })

        services.media.setSample(nil, artwork: nil, playing: false, position: 0)
        save("clipboard", size: wide, Desktop(size: wide) {
            NotchStage(model: model(state: .expanded, tab: .clipboard) { $0.clipboardState.selectedIndex = 1 })
        })
        // 노치 없는 화면의 아일랜드 + 파일 트레이
        save("island-tray", size: wide, Desktop(size: wide) {
            NotchStage(model: model(island: true, state: .expanded, tab: .tray))
        })

        Snapshotter.playSample(services, playing: true)
        let small = CGSize(width: 1000, height: 300)
        save("music-only", size: small, Desktop(size: small) { NotchStage(model: model(.small, state: .expanded)) })

        // 접힌 노치 양옆에 잠깐 뜨는 것들
        let strip = CGSize(width: 820, height: 64)
        let strips: [NotchViewModel] = [
            model(state: .collapsed),
            model(state: .peek) { $0.peek = NotchPeek(kind: .volume, symbol: "speaker.wave.2.fill", tint: .white, progress: 0.56) },
            model(state: .peek) { $0.peek = NotchPeek(kind: .clipboard, symbol: "doc.on.clipboard.fill", tint: .green, text: String(localized: "복사됨")) },
            model(state: .peek) { $0.peek = NotchPeek(kind: .audioDevice, symbol: "airpods.pro", tint: .white, text: "L 80% · R 75%") },
        ]
        let stripsSize = CGSize(width: strip.width + 80, height: CGFloat(strips.count) * (strip.height + 18) + 62)
        save("activities", size: stripsSize, ZStack {
            Wallpaper()
            VStack(spacing: 18) {
                ForEach(Array(strips.enumerated()), id: \.offset) { _, model in
                    Desktop(size: strip) { NotchStage(model: model) }
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(0.18)))
                        .shadow(color: .black.opacity(0.35), radius: 14, y: 6)
                }
            }
        })

        print("screenshots → \(outputDirectory.path)")
    }

    private static func render(_ view: some View, size: CGSize, to url: URL) {
        let rect = NSRect(origin: .zero, size: size)
        let hosting = NSHostingView(rootView: view.frame(width: size.width, height: size.height).environment(\.colorScheme, .dark))
        hosting.frame = rect
        let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: size.width, height: size.height),
                              styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = hosting
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(0.8))
        hosting.layoutSubtreeIfNeeded()
        hosting.display()
        // 2배 해상도로 그린다
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2),
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return }
        rep.size = size
        hosting.cacheDisplay(in: rect, to: rep)
        try? rep.representation(using: .jpeg, properties: [.compressionFactor: 0.88])?.write(to: url)
        window.orderOut(nil)
    }
}

/// 노치 창과 같은 크기로 화면 위 가운데에 노치 화면을 놓는다
private struct NotchStage: View {
    let model: NotchViewModel
    var body: some View {
        NotchRootView(model: model)
            .frame(width: model.geometry.windowFrame.width, height: model.geometry.windowFrame.height)
    }
}

/// 바탕화면 + 메뉴 막대. 노치 화면은 위 가운데에 올린다.
private struct Desktop<Content: View>: View {
    let size: CGSize
    @ViewBuilder var content: Content

    var body: some View {
        ZStack(alignment: .top) {
            Wallpaper()
            MenuBar()
            content
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .clipped()
    }
}

/// 앱 아이콘과 같은 색감의 바탕화면 (흐림 효과는 캡처에 안 잡혀서 방사형 그라데이션으로 번짐을 낸다)
private struct Wallpaper: View {
    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width, h = proxy.size.height
            ZStack {
                LinearGradient(colors: [Color(red: 0.10, green: 0.11, blue: 0.27), Color(red: 0.04, green: 0.05, blue: 0.13)],
                               startPoint: .top, endPoint: .bottom)
                glow(Color(red: 0.55, green: 0.36, blue: 0.96), opacity: 0.55, at: CGPoint(x: w * 0.5, y: h * 0.1), radius: w * 0.38)
                glow(Color(red: 0.13, green: 0.83, blue: 0.93), opacity: 0.32, at: CGPoint(x: w * 0.06, y: h * 0.95), radius: w * 0.32)
                glow(Color(red: 0.96, green: 0.45, blue: 0.71), opacity: 0.32, at: CGPoint(x: w * 0.95, y: h * 0.9), radius: w * 0.32)
            }
        }
    }

    private func glow(_ color: Color, opacity: Double, at center: CGPoint, radius: CGFloat) -> some View {
        RadialGradient(colors: [color.opacity(opacity), color.opacity(0)], center: .center, startRadius: 0, endRadius: radius)
            .frame(width: radius * 2, height: radius * 2)
            .position(center)
    }
}

/// 노치 높이(32)와 같은 메뉴 막대. 글자 없는 아이콘만 둬서 언어와 상관없게 한다.
private struct MenuBar: View {
    var body: some View {
        HStack(spacing: 18) {
            Image(systemName: "apple.logo").font(.system(size: 14, weight: .semibold))
            Spacer()
            Image(systemName: "wifi").font(.system(size: 13, weight: .semibold))
            Image(systemName: "battery.75percent").font(.system(size: 15))
            Image(systemName: "switch.2").font(.system(size: 13, weight: .semibold))
            Text(verbatim: "9:41").font(.system(size: 13, weight: .semibold)).monospacedDigit()
        }
        .foregroundStyle(.white.opacity(0.92))
        .padding(.horizontal, 20)
        .frame(height: 32)
        .background(Color.black.opacity(0.18))
    }
}
#endif
