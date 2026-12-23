#if DEBUG
import AppKit
import SwiftUI

extension KeyCleanPlugin {
    /// 스토어 그림용: 청소 중 화면을 PNG로 그린다 (키를 막지 않는다)
    @objc func debugRenderSamples(_ folder: NSURL) {
        let folder = folder as URL
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        session.debugShow(blocked: 214, endsIn: 52)
        let size = CGSize(width: 1280, height: 800)
        let rect = NSRect(origin: .zero, size: size)
        let hosting = NSHostingView(rootView: KeyCleanOverlay(session: session).frame(width: size.width, height: size.height))
        hosting.frame = rect
        let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: size.width, height: size.height),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.contentView = hosting
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        hosting.layoutSubtreeIfNeeded()
        hosting.display()
        if let rep = hosting.bitmapImageRepForCachingDisplay(in: rect) {
            hosting.cacheDisplay(in: rect, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: folder.appending(path: "keyclean-overlay.png"))
        }
        window.orderOut(nil)
    }
}
#endif
