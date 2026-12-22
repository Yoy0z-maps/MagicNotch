#if DEBUG
import AppKit
import SwiftUI

/// 개발용: 앱의 --plugin-check가 디버그 빌드 플러그인에 부르면 압축 창을 PNG로 그린다 (예시 상태, 실제 파일은 건드리지 않음)
extension CompressPlugin {
    @objc func debugRenderSamples(_ folder: NSURL) {
        let folder = folder as URL
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        service.debugShow(status: nil, progress: nil, result: L("\("Report.zip")을(를) 만들었습니다"))
        Self.render(CompressDropView(service: service, settings: settings, openSettings: {}),
                    size: CGSize(width: 380, height: 300), to: folder.appending(path: "compress-window.png"))
        service.debugShow(status: L("\("Photos 2026.zip") 만드는 중"), progress: 0.62, result: nil)
        Self.render(CompressDropView(service: service, settings: settings, openSettings: {}),
                    size: CGSize(width: 380, height: 300), to: folder.appending(path: "compress-window-busy.png"))
        service.debugShow(status: nil, progress: nil, result: nil)
    }

    static func render<V: View>(_ view: V, size: CGSize, to url: URL) {
        let rect = NSRect(origin: .zero, size: size)
        let hosting = NSHostingView(rootView: view.frame(width: size.width, height: size.height)
            .background(Color(nsColor: .windowBackgroundColor)))
        hosting.frame = rect
        let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: size.width, height: size.height),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = hosting
        // 스토어 그림은 밝은 모양으로 그린다
        window.appearance = NSAppearance(named: .aqua)
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        hosting.layoutSubtreeIfNeeded()
        hosting.display()
        guard let rep = hosting.bitmapImageRepForCachingDisplay(in: rect) else { return }
        hosting.cacheDisplay(in: rect, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
        window.orderOut(nil)
    }
}
#endif
