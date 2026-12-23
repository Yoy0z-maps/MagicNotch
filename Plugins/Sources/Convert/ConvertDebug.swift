#if DEBUG
import AppKit
import SwiftUI

extension ConvertPlugin {
    /// 스토어 그림용: 예시 목록이 있는 변환 창을 PNG로 그린다 (실제 파일은 건드리지 않음)
    @objc func debugRenderSamples(_ folder: NSURL) {
        let folder = folder as URL
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        service.debugShowSamples()
        let size = CGSize(width: 440, height: 470)
        let rect = NSRect(origin: .zero, size: size)
        let hosting = NSHostingView(rootView: ConvertView(service: service, openSettings: {})
            .frame(width: size.width, height: size.height)
            .background(Color(nsColor: .windowBackgroundColor)))
        hosting.frame = rect
        let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: size.width, height: size.height),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = hosting
        window.appearance = NSAppearance(named: .aqua)
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        hosting.layoutSubtreeIfNeeded()
        hosting.display()
        if let rep = hosting.bitmapImageRepForCachingDisplay(in: rect) {
            hosting.cacheDisplay(in: rect, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: folder.appending(path: "convert-window.png"))
        }
        window.orderOut(nil)
    }
}
#endif
