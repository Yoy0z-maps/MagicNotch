#if DEBUG
import AppKit
@preconcurrency import ScreenCaptureKit
import SwiftUI

/// 개발용: 앱의 --plugin-check가 디버그 빌드 플러그인에 부르면, 예시 이미지로 편집기·결과물·빠른 미리보기를 PNG로 그린다.
/// 실제 화면은 찍지 않는다.
extension CapturePlugin {
    @objc func debugRenderSamples(_ folder: NSURL) {
        let folder = folder as URL
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let base = Self.sampleImage()
        let scale: CGFloat = 2

        // 1) 주석·배경을 넣은 결과물
        let document = AnnotationDocument(base: base, scale: scale)
        document.annotations = [
            Annotation(tool: .rectangle, start: CGPoint(x: 60, y: 150), end: CGPoint(x: 520, y: 300), color: .systemRed, lineWidth: 8),
            Annotation(tool: .arrow, start: CGPoint(x: 900, y: 560), end: CGPoint(x: 560, y: 300), color: .systemRed, lineWidth: 8),
            Annotation(tool: .counter, start: CGPoint(x: 60, y: 150), end: .zero, color: .systemBlue, lineWidth: 8, number: 1),
            Annotation(tool: .counter, start: CGPoint(x: 640, y: 420), end: .zero, color: .systemBlue, lineWidth: 8, number: 2),
            {
                var h = Annotation(tool: .highlight, start: CGPoint(x: 600, y: 185), end: CGPoint(x: 1100, y: 185), color: .systemYellow, lineWidth: 8)
                h.points = stride(from: 600.0, through: 1100.0, by: 20.0).map { CGPoint(x: $0, y: 185 + sin($0 / 40) * 4) }
                return h
            }(),
            Annotation(tool: .pixelate, start: CGPoint(x: 600, y: 240), end: CGPoint(x: 1000, y: 290), color: .black, lineWidth: 8),
            Annotation(tool: .redact, start: CGPoint(x: 600, y: 320), end: CGPoint(x: 900, y: 360), color: .black, lineWidth: 8),
            Annotation(tool: .ellipse, start: CGPoint(x: 940, y: 600), end: CGPoint(x: 1160, y: 700), color: .systemGreen, lineWidth: 6),
            {
                var t = Annotation(tool: .text, start: CGPoint(x: 700, y: 600), end: .zero, color: .systemRed, lineWidth: 8)
                t.text = "Click here"
                return t
            }(),
        ]
        if let flat = AnnotationRenderer.export(document) { Self.write(flat, scale: scale, to: folder.appending(path: "capture-export-plain.png")) }
        document.background = BackgroundStyle(enabled: true, preset: 1, padding: 48, cornerRadius: 12, shadow: true)
        if let framed = AnnotationRenderer.export(document) { Self.write(framed, scale: scale, to: folder.appending(path: "capture-export-background.png")) }

        // 2) 편집기 창
        let file = CaptureFiles.temporaryFolder.appending(path: "sample.png")
        let item = CaptureItem(image: base, scale: scale, fileURL: file, isSaved: false)
        let editor = EditorWindowController(item: item, settings: settings, actions: DebugActions())
        editor.debugDocument.annotations = document.annotations
        editor.debugDocument.selection = document.annotations[1].id
        Self.snapshot(editor.debugWindow, size: NSSize(width: 900, height: 640), to: folder.appending(path: "capture-editor.png"))
        editor.close()

        // 3) 빠른 미리보기 (이미지 2장 + 녹화 1개)
        let quick = QuickAccessController()
        quick.debugRender(items: [
            item,
            CaptureItem(image: Self.sampleImage(tint: .systemTeal), scale: scale, fileURL: file, isSaved: true),
            CaptureItem(videoURL: file.deletingPathExtension().appendingPathExtension("mp4"), thumbnail: NSImage(cgImage: base, size: .zero), isSaved: true),
        ], hovering: 1, to: folder.appending(path: "capture-quick-access.png"))

        // 5) 형광펜을 실제 마우스 이벤트로 그어 본다 (물결 모양으로 끌기 → 점을 따라 그어졌는지)
        Self.debugFreehand(base: base, scale: scale, to: folder)

        // 4) 스크롤 캡처 조절판
        ScrollCaptureSession.debugRenderControls(to: folder.appending(path: "capture-scroll-controls.png"))
    }

    static func debugFreehand(base: CGImage, scale: CGFloat, to folder: URL) {
        let document = AnnotationDocument(base: base, scale: scale)
        document.tool = .highlight
        let canvas = EditorCanvasView(document: document)
        let window = NSWindow(contentRect: NSRect(x: -30000, y: -30000, width: 700, height: 500), styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = canvas
        canvas.frame = window.contentView?.bounds ?? .zero
        func event(_ type: NSEvent.EventType, _ x: CGFloat, _ y: CGFloat) -> NSEvent {
            // 창 좌표는 왼쪽 아래 원점
            NSEvent.mouseEvent(with: type, location: NSPoint(x: x, y: 500 - y), modifierFlags: [], timestamp: 0,
                               windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        }
        canvas.mouseDown(with: event(.leftMouseDown, 120, 250))
        for i in 1...60 {
            let x = 120 + CGFloat(i) * 7
            canvas.mouseDragged(with: event(.leftMouseDragged, x, 250 + sin(CGFloat(i) / 5) * 60))
        }
        canvas.mouseUp(with: event(.leftMouseUp, 540, 250))
        let a = document.annotations.first
        let summary = "형광펜 주석 \(document.annotations.count)개 · 점 \(a?.points.count ?? 0)개 · 범위 \(a.map { NSStringFromRect($0.bounds) } ?? "-")\n"
        try? summary.write(to: folder.appending(path: "capture-freehand.txt"), atomically: true, encoding: .utf8)
        if let image = AnnotationRenderer.export(document) { write(image, scale: scale, to: folder.appending(path: "capture-freehand.png")) }
        window.close()
    }

    static func snapshot(_ window: NSWindow, size: NSSize, to url: URL) {
        window.setContentSize(size)
        window.setFrameOrigin(NSPoint(x: -30000, y: -30000))
        window.orderFrontRegardless()
        window.contentView?.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        // 창 서버가 그린 모습 그대로 (화면 밖 창이라 사용자 화면에는 보이지 않는다)
        var captured: CGImage?
        let id = CGWindowID(window.windowNumber)
        let done = DispatchSemaphore(value: 0)
        Task.detached {
            if let content = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false),
               let scWindow = content.windows.first(where: { $0.windowID == id }) {
                let filter = SCContentFilter(desktopIndependentWindow: scWindow)
                let config = SCStreamConfiguration()
                config.width = Int(filter.contentRect.width * CGFloat(filter.pointPixelScale))
                config.height = Int(filter.contentRect.height * CGFloat(filter.pointPixelScale))
                config.ignoreShadowsSingleWindow = true
                config.showsCursor = false  // 그릴 때의 실제 마우스 포인터가 찍히지 않게
                captured = try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
            }
            done.signal()
        }
        while done.wait(timeout: .now()) == .timedOut {
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        }
        if let captured {
            try? NSBitmapImageRep(cgImage: captured).representation(using: .png, properties: [:])?.write(to: url)
        } else if let view = window.contentView, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
            view.cacheDisplay(in: view.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: url)
        }
        window.orderOut(nil)
    }

    static func render<V: View>(_ view: V, size: NSSize, to url: URL) {
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
        snapshot(window, size: size, to: url)
    }

    private static func write(_ image: CGImage, scale: CGFloat, to url: URL) {
        try? ImageEncoder.data(image, scale: scale, format: .png)?.write(to: url)
    }

    /// 가짜 앱 화면 (실제 화면을 찍지 않는다)
    static func sampleImage(tint: NSColor = .systemIndigo) -> CGImage {
        let width = 1200, height = 760
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: width, height: height).fill()
        NSColor(white: 0.93, alpha: 1).setFill()
        NSRect(x: 0, y: 0, width: width, height: 70).fill()
        for (i, color) in [NSColor.systemRed, .systemYellow, .systemGreen].enumerated() {
            color.setFill()
            NSBezierPath(ovalIn: NSRect(x: 30 + i * 40, y: 22, width: 26, height: 26)).fill()
        }
        let title: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 44, weight: .bold), .foregroundColor: NSColor.black]
        ("Magic Notch" as NSString).draw(at: NSPoint(x: 80, y: 170), withAttributes: title)
        let body: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 28), .foregroundColor: NSColor.darkGray]
        for (i, line) in ["Capture an area, a window or a whole page.", "Secret API key: sk-test-1234567890",
                          "Pin it, annotate it, share it.", "Email: someone@example.com"].enumerated() {
            (line as NSString).draw(at: NSPoint(x: 610, y: 165 + i * 75), withAttributes: body)
        }
        tint.withAlphaComponent(0.85).setFill()
        NSBezierPath(roundedRect: NSRect(x: 80, y: 360, width: 440, height: 300), xRadius: 24, yRadius: 24).fill()
        NSGraphicsContext.restoreGraphicsState()
        return context.makeImage()!
    }
}

private final class DebugActions: CaptureItemActions {
    func copy(_ item: CaptureItem) {}
    func save(_ item: CaptureItem) {}
    func saveAs(_ item: CaptureItem) {}
    func edit(_ item: CaptureItem) {}
    func pin(_ item: CaptureItem) {}
    func pin(image: CGImage, scale: CGFloat) {}
    func addToTray(_ item: CaptureItem) {}
    func reveal(_ item: CaptureItem) {}
    func delete(_ item: CaptureItem) {}
    func replaceImage(of item: CaptureItem, with image: CGImage) {}
    func convertToGIF(_ item: CaptureItem) {}
}
#endif
