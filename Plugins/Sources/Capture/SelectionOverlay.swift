import AppKit
import CaptureCore

/// 영역 선택 화면에서 무엇을 고르는지
enum SelectionMode {
    /// 드래그로 영역, 클릭하면 그 자리의 창
    case area
    /// 창 고르기 (Space로 영역 선택과 바꿀 수 있다)
    case window
    /// 드래그로 영역만 (스크롤 캡처·글자 인식)
    case regionOnly
    /// 드래그로 녹화할 영역, 클릭하면 화면 전체
    case record
}

enum SelectionResult {
    /// 화면 안 좌표(왼쪽 위 원점, 점)의 영역
    case area(ScreenSnapshot, CGRect)
    case window(WindowInfo, ScreenSnapshot)
    case fullScreen(ScreenSnapshot)
}

/// 찍어 둔 화면 위에 띄우는 선택 화면 (화면마다 창 하나)
@MainActor
final class SelectionOverlay {
    private var windows: [NSWindow] = []
    private var completion: ((SelectionResult?) -> Void)?

    init(snapshots: [ScreenSnapshot], mode: SelectionMode, completion: @escaping (SelectionResult?) -> Void) {
        self.completion = completion
        let windowList = WindowInfo.onScreen()
        for snapshot in snapshots {
            let window = OverlayWindow(contentRect: snapshot.screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
            window.level = .screenSaver
            window.backgroundColor = .black
            window.isOpaque = true
            window.hasShadow = false
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            window.acceptsMouseMovedEvents = true
            window.isReleasedWhenClosed = false

            let container = NSView(frame: NSRect(origin: .zero, size: snapshot.screen.frame.size))
            container.wantsLayer = true
            container.layer?.contents = snapshot.image
            container.layer?.contentsGravity = .resize
            let selection = SelectionView(frame: container.bounds, snapshot: snapshot, mode: mode, windows: windowList)
            selection.autoresizingMask = [.width, .height]
            selection.onFinish = { [weak self] result in self?.finish(result) }
            selection.onActivity = { [weak self] active in
                // 다른 화면의 선택 화면들은 마우스가 떠나면 표시를 지운다
                guard active, let self else { return }
                for case let other as SelectionView in self.windows.compactMap({ $0.contentView?.subviews.first }) where other !== selection {
                    other.clearHover()
                }
            }
            container.addSubview(selection)
            window.contentView = container
            windows.append(window)
        }
    }

    func show() {
        NSApp.activate()
        for window in windows {
            window.makeKeyAndOrderFront(nil)
        }
        // 마우스가 있는 화면을 키 창으로
        let mouse = NSEvent.mouseLocation
        if let window = windows.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? windows.first {
            window.makeKey()
            window.makeFirstResponder(window.contentView?.subviews.first)
        }
        NSCursor.crosshair.set()
    }

    private func finish(_ result: SelectionResult?) {
        guard let completion else { return }
        self.completion = nil
        for window in windows { window.orderOut(nil) }
        windows = []
        NSCursor.arrow.set()
        completion(result)
    }
}

private final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// 어둡게 덮고, 선택 영역·창 강조·십자선·돋보기·안내를 그린다
private final class SelectionView: NSView {
    var onFinish: ((SelectionResult?) -> Void)?
    var onActivity: ((Bool) -> Void)?

    private let snapshot: ScreenSnapshot
    private let mode: SelectionMode
    /// 이 화면 안 좌표로 바꾼 창 목록 (앞 창부터)
    private let windows: [(info: WindowInfo, local: CGRect)]
    private var windowMode: Bool
    private var mouse: CGPoint?
    private var dragStart: CGPoint?
    private var dragCurrent: CGPoint?
    private var hovered: (info: WindowInfo, local: CGRect)?

    init(frame: NSRect, snapshot: ScreenSnapshot, mode: SelectionMode, windows: [WindowInfo]) {
        self.snapshot = snapshot
        self.mode = mode
        let origin = snapshot.screen.topLeftFrame.origin
        let bounds = CGRect(origin: .zero, size: snapshot.screen.frame.size)
        self.windows = windows.compactMap { info in
            let local = info.frame.offsetBy(dx: -origin.x, dy: -origin.y).intersection(bounds)
            return local.isEmpty ? nil : (info, local)
        }
        windowMode = mode == .window
        super.init(frame: frame)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                       owner: self, userInfo: nil))
    }

    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }

    func clearHover() {
        mouse = nil
        hovered = nil
        needsDisplay = true
    }

    private var allowsWindows: Bool { mode == .area || mode == .window }

    private func point(_ event: NSEvent) -> CGPoint {
        let p = convert(event.locationInWindow, from: nil)
        return CGPoint(x: min(max(p.x, 0), bounds.width), y: min(max(p.y, 0), bounds.height))
    }

    private var dragRect: CGRect? {
        guard let dragStart, let dragCurrent else { return nil }
        let rect = AnnotationGeometry.rect(from: dragStart, to: dragCurrent)
        return rect.width >= 4 && rect.height >= 4 ? rect : nil
    }

    // MARK: 마우스·키

    override func mouseMoved(with event: NSEvent) {
        mouse = point(event)
        onActivity?(true)
        window?.makeKey()
        window?.makeFirstResponder(self)
        updateHover()
        needsDisplay = true
    }

    override func mouseExited(with event: NSEvent) {
        clearHover()
    }

    private func updateHover() {
        guard allowsWindows, dragStart == nil, let mouse else {
            hovered = nil
            return
        }
        hovered = windows.first { $0.local.contains(mouse) }
    }

    override func mouseDown(with event: NSEvent) {
        let p = point(event)
        dragStart = p
        dragCurrent = p
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        dragCurrent = point(event)
        mouse = dragCurrent
        hovered = nil
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        dragCurrent = point(event)
        defer {
            dragStart = nil
            dragCurrent = nil
            needsDisplay = true
        }
        if let rect = dragRect, !windowMode {
            onFinish?(.area(snapshot, rect))
            return
        }
        // 드래그 없이 클릭
        switch mode {
        case .record:
            onFinish?(.fullScreen(snapshot))
        case .area, .window:
            mouse = dragCurrent
            updateHover()
            if let hovered { onFinish?(.window(hovered.info, snapshot)) }
        case .regionOnly:
            break
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        onFinish?(nil)
    }

    override func keyDown(with event: NSEvent) {
        switch Int(event.keyCode) {
        case 53: // esc
            onFinish?(nil)
        case 49 where allowsWindows: // space: 창 고르기 ↔ 영역 선택
            windowMode.toggle()
            updateHover()
            needsDisplay = true
        case 36 where mode == .record, 76 where mode == .record: // return: 화면 전체 녹화
            onFinish?(.fullScreen(snapshot))
        default:
            super.keyDown(with: event)
        }
    }

    // MARK: 그리기

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }

        let highlight: CGRect? = dragRect ?? ((windowMode || (allowsWindows && dragStart == nil)) ? hovered?.local : nil)

        // 선택한 곳 밖을 어둡게
        context.setFillColor(NSColor.black.withAlphaComponent(0.38).cgColor)
        context.addRect(bounds)
        if let highlight { context.addRect(highlight) }
        context.fillPath(using: .evenOdd)

        if let rect = dragRect {
            context.setStrokeColor(NSColor.white.cgColor)
            context.setLineWidth(1)
            context.stroke(rect.insetBy(dx: 0.5, dy: 0.5))
            drawSizeLabel(for: rect)
        } else if let window = hovered?.local, highlight != nil {
            context.setFillColor(NSColor.controlAccentColor.withAlphaComponent(0.16).cgColor)
            context.fill(window)
            context.setStrokeColor(NSColor.controlAccentColor.cgColor)
            context.setLineWidth(2)
            context.stroke(window.insetBy(dx: 1, dy: 1))
        }

        if let mouse, dragStart == nil, !windowMode {
            drawCrosshair(at: mouse, in: context)
        }
        if let mouse, !windowMode {
            drawLoupe(at: mouse, in: context)
        }
        drawHint()
    }

    private func drawCrosshair(at point: CGPoint, in context: CGContext) {
        context.saveGState()
        context.setLineWidth(1)
        context.setStrokeColor(NSColor.black.withAlphaComponent(0.35).cgColor)
        context.setLineDash(phase: 0, lengths: [4, 4])
        context.move(to: CGPoint(x: 0, y: point.y + 0.5)); context.addLine(to: CGPoint(x: bounds.width, y: point.y + 0.5))
        context.move(to: CGPoint(x: point.x + 0.5, y: 0)); context.addLine(to: CGPoint(x: point.x + 0.5, y: bounds.height))
        context.strokePath()
        context.setStrokeColor(NSColor.white.withAlphaComponent(0.75).cgColor)
        context.setLineDash(phase: 4, lengths: [4, 4])
        context.move(to: CGPoint(x: 0, y: point.y + 0.5)); context.addLine(to: CGPoint(x: bounds.width, y: point.y + 0.5))
        context.move(to: CGPoint(x: point.x + 0.5, y: 0)); context.addLine(to: CGPoint(x: point.x + 0.5, y: bounds.height))
        context.strokePath()
        context.restoreGState()
    }

    /// 마우스 주변을 크게 보여 주는 돋보기와 좌표
    private func drawLoupe(at point: CGPoint, in context: CGContext) {
        let size: CGFloat = 112
        let zoom: CGFloat = 8
        let scale = snapshot.scale
        let sourceSide = size / zoom * scale
        let source = CGRect(x: point.x * scale - sourceSide / 2, y: point.y * scale - sourceSide / 2, width: sourceSide, height: sourceSide)
        guard let crop = snapshot.image.cropping(to: source.integral) else { return }
        var origin = CGPoint(x: point.x + 24, y: point.y + 24)
        if origin.x + size > bounds.width { origin.x = point.x - 24 - size }
        if origin.y + size + 22 > bounds.height { origin.y = point.y - 24 - size - 22 }
        let frame = CGRect(origin: origin, size: CGSize(width: size, height: size))

        context.saveGState()
        context.addEllipse(in: frame)
        context.clip()
        context.interpolationQuality = .none
        context.translateBy(x: 0, y: frame.maxY + frame.minY)
        context.scaleBy(x: 1, y: -1)
        context.draw(crop, in: frame)
        context.restoreGState()

        context.saveGState()
        let pixel = zoom / scale * scale
        let center = CGRect(x: frame.midX - pixel / 2, y: frame.midY - pixel / 2, width: pixel, height: pixel)
        context.setStrokeColor(NSColor.controlAccentColor.cgColor)
        context.setLineWidth(1.5)
        context.stroke(center)
        context.setStrokeColor(NSColor.white.cgColor)
        context.setLineWidth(3)
        context.strokeEllipse(in: frame)
        context.restoreGState()

        let text = "\(Int(point.x)), \(Int(point.y))" as NSString
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium),
            .foregroundColor: NSColor.white,
        ]
        let textSize = text.size(withAttributes: attributes)
        let label = CGRect(x: frame.midX - textSize.width / 2 - 6, y: frame.maxY + 4, width: textSize.width + 12, height: textSize.height + 4)
        NSColor.black.withAlphaComponent(0.7).setFill()
        NSBezierPath(roundedRect: label, xRadius: 5, yRadius: 5).fill()
        text.draw(at: CGPoint(x: label.minX + 6, y: label.minY + 2), withAttributes: attributes)
    }

    private func drawSizeLabel(for rect: CGRect) {
        let scale = snapshot.scale
        let text = "\(Int((rect.width * scale).rounded())) × \(Int((rect.height * scale).rounded()))" as NSString
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: NSColor.white,
        ]
        let size = text.size(withAttributes: attributes)
        var label = CGRect(x: rect.minX, y: rect.maxY + 6, width: size.width + 14, height: size.height + 6)
        if label.maxY > bounds.height - 4 { label.origin.y = rect.maxY - label.height - 6 }
        NSColor.black.withAlphaComponent(0.72).setFill()
        NSBezierPath(roundedRect: label, xRadius: 6, yRadius: 6).fill()
        text.draw(at: CGPoint(x: label.minX + 7, y: label.minY + 3), withAttributes: attributes)
    }

    private func drawHint() {
        guard mouse != nil || NSMouseInRect(NSEvent.mouseLocation, snapshot.screen.frame, false) else { return }
        let text: String = switch mode {
        case .area where windowMode, .window where windowMode:
            L("클릭해서 창 캡처 · Space 영역 선택 · esc 취소")
        case .area, .window:
            L("드래그해서 영역 선택 · 클릭하면 창 · Space 창 선택 · esc 취소")
        case .regionOnly:
            L("드래그해서 영역 선택 · esc 취소")
        case .record:
            L("드래그해서 녹화할 영역 선택 · 클릭하면 화면 전체 · esc 취소")
        }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13, weight: .medium),
            .foregroundColor: NSColor.white,
        ]
        let string = text as NSString
        let size = string.size(withAttributes: attributes)
        let top = snapshot.screen.safeAreaInsets.top + 14
        let rect = CGRect(x: bounds.midX - size.width / 2 - 14, y: top, width: size.width + 28, height: size.height + 12)
        NSColor.black.withAlphaComponent(0.7).setFill()
        NSBezierPath(roundedRect: rect, xRadius: rect.height / 2, yRadius: rect.height / 2).fill()
        string.draw(at: CGPoint(x: rect.minX + 14, y: rect.minY + 6), withAttributes: attributes)
    }
}
