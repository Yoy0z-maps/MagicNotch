import AppKit

/// 화면 위에 띄워 두는(고정) 이미지 창
@MainActor
final class PinWindowController: NSObject, NSWindowDelegate {
    var onClose: (() -> Void)?
    private let panel: PinPanel
    private let image: CGImage
    private let scale: CGFloat
    private let pointSize: NSSize
    private var zoom: CGFloat = 1

    init(image: CGImage, scale: CGFloat) {
        self.image = image
        self.scale = scale
        pointSize = NSSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale)
        // 처음에는 화면의 70%를 넘지 않게
        let visible = (NSScreen.underMouse ?? NSScreen.main)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let fit = min(1, visible.width * 0.7 / pointSize.width, visible.height * 0.7 / pointSize.height)
        let size = NSSize(width: pointSize.width * fit, height: pointSize.height * fit)
        let origin = NSPoint(x: visible.midX - size.width / 2, y: visible.midY - size.height / 2)
        panel = PinPanel(contentRect: NSRect(origin: origin, size: size), styleMask: [.borderless, .nonactivatingPanel, .resizable],
                         backing: .buffered, defer: false)
        zoom = fit
        super.init()
        panel.delegate = self
        panel.level = .floating
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.hasShadow = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentAspectRatio = pointSize
        panel.minSize = NSSize(width: 60, height: 60 * pointSize.height / max(pointSize.width, 1))

        let view = PinView(frame: NSRect(origin: .zero, size: size), image: image)
        view.autoresizingMask = [.width, .height]
        view.controller = self
        panel.contentView = view
    }

    func show() {
        panel.orderFrontRegardless()
        panel.makeKey()
    }

    func close() {
        panel.close()
    }

    func windowWillClose(_ notification: Notification) {
        onClose?()
    }

    fileprivate func zoom(by factor: CGFloat, around point: NSPoint) {
        let newZoom = min(max(zoom * factor, 0.1), 4)
        guard newZoom != zoom else { return }
        zoom = newZoom
        var frame = panel.frame
        let anchorX = (point.x / frame.width), anchorY = (point.y / frame.height)
        let size = NSSize(width: pointSize.width * zoom, height: pointSize.height * zoom)
        frame.origin.x += (frame.width - size.width) * anchorX
        frame.origin.y += (frame.height - size.height) * anchorY
        frame.size = size
        panel.setFrame(frame, display: true)
    }

    fileprivate func actualSize() {
        zoom = 1
        var frame = panel.frame
        let center = NSPoint(x: frame.midX, y: frame.midY)
        frame.size = pointSize
        frame.origin = NSPoint(x: center.x - pointSize.width / 2, y: center.y - pointSize.height / 2)
        panel.setFrame(frame, display: true)
    }

    fileprivate func setOpacity(_ value: CGFloat) {
        panel.alphaValue = value
    }

    fileprivate func copy() {
        CapturePasteboard.copy(image: image, scale: scale)
    }

    fileprivate func saveAs() {
        let save = NSSavePanel()
        save.nameFieldStringValue = CaptureFiles.screenshotName(ext: "png")
        NSApp.activate()
        guard save.runModal() == .OK, let url = save.url,
              let data = ImageEncoder.data(image, scale: scale, format: url.pathExtension.lowercased() == "jpg" ? .jpeg : .png) else { return }
        try? data.write(to: url)
    }

    fileprivate func toggleLock() {
        // 클릭이 뒤로 지나가게 (잠금). 메뉴 막대 메뉴의 "고정 이미지 모두 닫기"로 정리할 수 있다.
        panel.ignoresMouseEvents.toggle()
    }
}

private final class PinPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

private final class PinView: NSView {
    weak var controller: PinWindowController?
    private let image: CGImage
    private var closeButton: NSButton!
    private var tracking: NSTrackingArea?

    init(frame: NSRect, image: CGImage) {
        self.image = image
        super.init(frame: frame)
        wantsLayer = true
        layer?.contents = image
        layer?.contentsGravity = .resize
        layer?.cornerRadius = 4
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.white.withAlphaComponent(0.25).cgColor

        closeButton = NSButton(image: NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: L("닫기"))!,
                               target: self, action: #selector(closePin))
        closeButton.isBordered = false
        closeButton.contentTintColor = .white
        closeButton.frame = NSRect(x: 6, y: frame.height - 26, width: 20, height: 20)
        closeButton.autoresizingMask = [.maxXMargin, .minYMargin]
        closeButton.isHidden = true
        addSubview(closeButton)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var acceptsFirstResponder: Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways], owner: self, userInfo: nil)
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) { closeButton.isHidden = false }
    override func mouseExited(with event: NSEvent) { closeButton.isHidden = true }

    @objc private func closePin() { controller?.close() }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            controller?.close()
        } else {
            window?.makeKey()
            super.mouseDown(with: event)
        }
    }

    override func scrollWheel(with event: NSEvent) {
        let delta = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY / 200 : event.scrollingDeltaY / 20
        controller?.zoom(by: 1 + delta, around: convert(event.locationInWindow, from: nil))
    }

    override func magnify(with event: NSEvent) {
        controller?.zoom(by: 1 + event.magnification, around: convert(event.locationInWindow, from: nil))
    }

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 53: controller?.close() // esc
        case 8 where event.modifierFlags.contains(.command): controller?.copy() // ⌘C
        case 29 where event.modifierFlags.contains(.command): controller?.actualSize() // ⌘0
        default: super.keyDown(with: event)
        }
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        menu.addItem(withTitle: L("복사"), action: #selector(copyImage), keyEquivalent: "").target = self
        menu.addItem(withTitle: L("다른 이름으로 저장…"), action: #selector(saveImage), keyEquivalent: "").target = self
        menu.addItem(withTitle: L("실제 크기"), action: #selector(actualSize), keyEquivalent: "").target = self
        let opacity = NSMenuItem(title: L("불투명도"), action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for value in [100, 75, 50, 25] {
            let item = sub.addItem(withTitle: "\(value)%", action: #selector(setOpacity(_:)), keyEquivalent: "")
            item.target = self
            item.tag = value
            item.state = Int(((window?.alphaValue ?? 1) * 100).rounded()) == value ? .on : .off
        }
        opacity.submenu = sub
        menu.addItem(opacity)
        menu.addItem(withTitle: L("클릭 통과 (잠금)"), action: #selector(lock), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: L("닫기"), action: #selector(closePin), keyEquivalent: "").target = self
        return menu
    }

    @objc private func copyImage() { controller?.copy() }
    @objc private func saveImage() { controller?.saveAs() }
    @objc private func actualSize() { controller?.actualSize() }
    @objc private func setOpacity(_ sender: NSMenuItem) { controller?.setOpacity(CGFloat(sender.tag) / 100) }
    @objc private func lock() { controller?.toggleLock() }
}
