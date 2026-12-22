import AppKit
import CaptureCore
@preconcurrency import ScreenCaptureKit
import SwiftUI

/// 스크롤 캡처: 고른 영역을 계속 찍어 스크롤한 만큼 이어 붙인다.
/// 사용자가 직접 스크롤하거나, 손쉬운 사용 권한이 있으면 자동으로 스크롤한다.
@MainActor
final class ScrollCaptureSession {
    private let snapshot: ScreenSnapshot
    private let rect: CGRect
    private let completion: (CGImage?, CGFloat) -> Void
    private let stitcher = ScrollStitcher(maxHeight: 40_000)
    private let model = ScrollCaptureModel()
    private var frameWindow: NSWindow?
    private var controlPanel: NSPanel?
    private var loop: Task<Void, Never>?
    private var finished = false
    private var unchangedInARow = 0

    /// - Parameter rect: 화면 안 좌표(왼쪽 위 원점, 점)
    init(snapshot: ScreenSnapshot, rect: CGRect, completion: @escaping (CGImage?, CGFloat) -> Void) {
        self.snapshot = snapshot
        self.rect = rect.integral
        self.completion = completion
        model.canAutoScroll = AXIsProcessTrusted()
    }

    func start() {
        showFrame()
        showControls()
        loop = Task { [weak self] in await self?.run() }
    }

    /// 단축키를 다시 누르면 끝낸다
    func finish() {
        guard !finished else { return }
        finished = true
        loop?.cancel()
        close()
        let image = stitcher.makeImage()?.makeCGImage()
        completion(image, snapshot.scale)
    }

    func cancel() {
        guard !finished else { return }
        finished = true
        loop?.cancel()
        close()
        completion(nil, snapshot.scale)
    }

    private func close() {
        frameWindow?.orderOut(nil)
        controlPanel?.orderOut(nil)
        frameWindow = nil
        controlPanel = nil
    }

    private func run() async {
        let filter: SCContentFilter
        do {
            let content = try await ScreenGrabber.shareableContent()
            let pid = ProcessInfo.processInfo.processIdentifier
            guard let display = content.displays.first(where: { $0.displayID == snapshot.display.displayID }) else { return cancel() }
            filter = SCContentFilter(display: display, excludingApplications: content.applications.filter { $0.processID == pid },
                                     exceptingWindows: [])
        } catch {
            return cancel()
        }
        let config = SCStreamConfiguration()
        config.sourceRect = rect
        config.width = Int(rect.width * snapshot.scale)
        config.height = Int(rect.height * snapshot.scale)
        config.showsCursor = false
        config.captureResolution = .best

        while !Task.isCancelled, !finished {
            if let cg = try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config),
               let frame = RGBAImage(cgImage: cg) {
                handle(stitcher.add(frame))
            }
            if finished { return }
            if model.autoScrolling {
                scrollOnce()
                try? await Task.sleep(for: .milliseconds(320))
            } else {
                try? await Task.sleep(for: .milliseconds(140))
            }
        }
    }

    private func handle(_ result: ScrollStitcher.AddResult) {
        model.height = Int(CGFloat(stitcher.height) / snapshot.scale)
        switch result {
        case .first, .appended:
            unchangedInARow = 0
            model.warning = nil
        case .unchanged:
            unchangedInARow += 1
            // 자동 스크롤이 끝까지 내려갔다
            if model.autoScrolling, unchangedInARow >= 3 { finish() }
        case .noMatch:
            model.warning = L("너무 빨리 스크롤했습니다. 조금 위로 되돌려 주세요.")
        case .limitReached:
            finish()
        }
    }

    private func scrollOnce() {
        // 마우스가 있는 창이 스크롤을 받으므로 영역 가운데에 둔다
        let global = snapshot.screen.topLeftFrame.origin
        let center = CGPoint(x: global.x + rect.midX, y: global.y + rect.midY)
        CGWarpMouseCursorPosition(center)
        let amount = Int32(max(40, rect.height * 0.45))
        guard let event = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: -amount, wheel2: 0, wheel3: 0) else { return }
        event.location = center
        event.post(tap: .cghidEventTap)
    }

    // MARK: 창

    private func showFrame() {
        let screenFrame = snapshot.screen.frame
        // 화면 안 좌표(위 원점) → AppKit 전역 좌표(아래 원점)
        let appKitRect = NSRect(x: screenFrame.minX + rect.minX, y: screenFrame.maxY - rect.maxY, width: rect.width, height: rect.height)
        let window = NSWindow(contentRect: appKitRect.insetBy(dx: -3, dy: -3), styleMask: .borderless, backing: .buffered, defer: false)
        window.level = .statusBar
        window.isOpaque = false
        window.backgroundColor = .clear
        window.ignoresMouseEvents = true
        window.hasShadow = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        let border = NSView()
        border.wantsLayer = true
        border.layer?.borderColor = NSColor.systemRed.cgColor
        border.layer?.borderWidth = 2
        border.layer?.cornerRadius = 3
        window.contentView = border
        window.orderFrontRegardless()
        frameWindow = window
    }

    private func showControls() {
        let screenFrame = snapshot.screen.frame
        let size = NSSize(width: 420, height: 92)
        let below = screenFrame.maxY - rect.maxY - 12 - size.height
        var origin = NSPoint(x: screenFrame.minX + rect.midX - size.width / 2, y: below)
        if below < snapshot.screen.visibleFrame.minY {
            origin.y = screenFrame.maxY - rect.minY + 12
            if origin.y + size.height > snapshot.screen.visibleFrame.maxY {
                origin.y = screenFrame.maxY - rect.maxY + 12
            }
        }
        origin.x = min(max(origin.x, screenFrame.minX + 8), screenFrame.maxX - size.width - 8)
        let panel = NSPanel(contentRect: NSRect(origin: origin, size: size), styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.contentView = FirstMouseHostingView(rootView: ScrollCaptureControls(
            model: model,
            done: { [weak self] in self?.finish() },
            cancel: { [weak self] in self?.cancel() }
        ))
        panel.orderFrontRegardless()
        controlPanel = panel
    }
}

#if DEBUG
extension ScrollCaptureSession {
    static func debugRenderControls(to url: URL) {
        let model = ScrollCaptureModel()
        model.height = 2480
        model.canAutoScroll = true
        model.warning = L("너무 빨리 스크롤했습니다. 조금 위로 되돌려 주세요.")
        CapturePlugin.render(ScrollCaptureControls(model: model, done: {}, cancel: {}).padding(10).background(Color.gray),
                             size: NSSize(width: 440, height: 112), to: url)
    }
}
#endif

@MainActor
@Observable
final class ScrollCaptureModel {
    var height = 0
    var warning: String?
    var autoScrolling = false
    var canAutoScroll = false
}

private struct ScrollCaptureControls: View {
    @Bindable var model: ScrollCaptureModel
    let done: () -> Void
    let cancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.down.doc").foregroundStyle(.red)
                Text(model.autoScrolling ? L("자동으로 스크롤하는 중…") : L("빨간 테두리 안을 천천히 아래로 스크롤하세요"))
                    .font(.callout.weight(.medium))
                Spacer()
                Text(verbatim: "\(model.height) pt")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            if let warning = model.warning {
                Text(warning).font(.caption).foregroundStyle(.orange)
            }
            HStack {
                if model.canAutoScroll {
                    Toggle(L("자동 스크롤"), isOn: $model.autoScrolling)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                }
                Spacer()
                Button(L("취소"), action: cancel)
                Button(L("완료"), action: done)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(12)
        .frame(width: 420, height: 92)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
