import AppKit
import SwiftUI

/// 캡처 직후 화면 왼쪽 아래에 뜨는 빠른 미리보기 (여러 장이 쌓인다)
@MainActor
final class QuickAccessController {
    weak var actions: (any CaptureItemActions)?
    private var panel: NSPanel?
    private let model = QuickAccessModel()
    private var screen: NSScreen?
    private var dismissTasks: [UUID: Task<Void, Never>] = [:]

    static let cardWidth: CGFloat = 236
    static let maxItems = 5
    /// 손대지 않으면 이 시간 뒤에 닫는다
    static let lifetime: Duration = .seconds(14)

    func show(_ item: CaptureItem, on screen: NSScreen?) {
        if let screen { self.screen = screen }
        model.items.insert(item, at: 0)
        while model.items.count > Self.maxItems, let last = model.items.last { remove(last) }
        ensurePanel()
        layout()
        scheduleDismiss(item)
    }

    func remove(_ item: CaptureItem) {
        dismissTasks.removeValue(forKey: item.id)?.cancel()
        model.items.removeAll { $0 === item }
        if model.items.isEmpty {
            panel?.orderOut(nil)
        } else {
            layout()
        }
    }

    func closeAll() {
        for task in dismissTasks.values { task.cancel() }
        dismissTasks = [:]
        model.items = []
        panel?.orderOut(nil)
    }

    fileprivate func hovering(_ item: CaptureItem, _ hovering: Bool) {
        if hovering {
            dismissTasks.removeValue(forKey: item.id)?.cancel()
        } else {
            scheduleDismiss(item)
        }
    }

    private func scheduleDismiss(_ item: CaptureItem) {
        dismissTasks[item.id]?.cancel()
        dismissTasks[item.id] = Task { [weak self, weak item] in
            try? await Task.sleep(for: Self.lifetime)
            guard !Task.isCancelled, let self, let item else { return }
            self.remove(item)
        }
    }

    private func ensurePanel() {
        guard panel == nil else { return }
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let view = QuickAccessStack(model: model, controller: self)
        panel.contentView = FirstMouseHostingView(rootView: view)
        self.panel = panel
    }

    private func layout() {
        guard let panel else { return }
        let target = screen ?? NSScreen.underMouse ?? NSScreen.main
        guard let visible = target?.visibleFrame else { return }
        let heights = model.items.map { Self.cardHeight(for: $0) }
        let height = heights.reduce(0, +) + CGFloat(max(0, heights.count - 1)) * 10 + 24
        let frame = NSRect(x: visible.minX + 8, y: visible.minY + 8, width: Self.cardWidth + 24, height: height)
        panel.setFrame(frame, display: true)
        panel.orderFrontRegardless()
    }

    static func cardHeight(for item: CaptureItem) -> CGFloat {
        let size = item.thumbnail.size
        guard size.width > 0 else { return 140 }
        return min(max(cardWidth * size.height / size.width, 96), 220)
    }

    fileprivate var itemActions: (any CaptureItemActions)? { actions }

    #if DEBUG
    func debugRender(items: [CaptureItem], hovering: Int, to url: URL) {
        model.items = items
        let heights = items.map { Self.cardHeight(for: $0) }
        let size = NSSize(width: Self.cardWidth + 24, height: heights.reduce(0, +) + CGFloat(items.count - 1) * 10 + 24)
        let view = QuickAccessStack(model: model, controller: self, debugHover: items[hovering].id)
            .background(LinearGradient(colors: [.blue, .purple], startPoint: .top, endPoint: .bottom))
        CapturePlugin.render(view, size: size, to: url)
    }
    #endif
}

@MainActor
@Observable
final class QuickAccessModel {
    var items: [CaptureItem] = []
}

/// 비활성 패널에서도 첫 클릭이 버튼에 바로 닿게
final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

private struct QuickAccessStack: View {
    let model: QuickAccessModel
    let controller: QuickAccessController
    var debugHover: UUID?

    var body: some View {
        VStack(spacing: 10) {
            Spacer(minLength: 0)
            ForEach(model.items.reversed()) { item in
                QuickAccessCard(item: item, controller: controller, hovering: item.id == debugHover)
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .padding(12)
        .animation(.spring(duration: 0.3), value: model.items.map(\.id))
    }
}

private struct QuickAccessCard: View {
    let item: CaptureItem
    let controller: QuickAccessController
    @State var hovering = false

    private var actions: (any CaptureItemActions)? { controller.itemActions }

    var body: some View {
        ZStack {
            Image(nsImage: item.thumbnail)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: QuickAccessController.cardWidth, height: QuickAccessController.cardHeight(for: item))
                .clipped()

            if hovering {
                Color.black.opacity(0.45)
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        pill(L("복사"), "doc.on.doc") { actions?.copy(item); controller.remove(item) }
                        pill(item.isSaved ? L("보기") : L("저장"), item.isSaved ? "folder" : "square.and.arrow.down") {
                            if item.isSaved { actions?.reveal(item) } else { actions?.save(item) }
                        }
                    }
                    HStack(spacing: 8) {
                        pill(item.kind == .video ? L("다듬기") : L("편집"), item.kind == .video ? "scissors" : "pencil.tip.crop.circle") {
                            actions?.edit(item); controller.remove(item)
                        }
                        if item.kind == .image {
                            pill(L("고정하기"), "pin") { actions?.pin(item); controller.remove(item) }
                        } else if !item.isGIF {
                            pill("GIF", "photo.stack") { actions?.convertToGIF(item) }
                        }
                    }
                }
                VStack {
                    HStack {
                        corner("xmark", help: L("닫기")) { controller.remove(item) }
                        Spacer()
                        corner("tray.and.arrow.down", help: L("파일 트레이에 담기")) { actions?.addToTray(item); controller.remove(item) }
                        corner("trash", help: L("삭제")) { actions?.delete(item) }
                    }
                    Spacer()
                }
                .padding(6)
            }

            if item.kind == .video {
                VStack {
                    Spacer()
                    HStack {
                        Label { Text(verbatim: item.isGIF ? "GIF" : "MP4") } icon: { Image(systemName: item.isGIF ? "photo.stack" : "video.fill") }
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6).padding(.vertical, 3)
                            .background(.black.opacity(0.6), in: Capsule())
                            .foregroundStyle(.white)
                        Spacer()
                    }
                }
                .padding(6)
            }
        }
        .frame(width: QuickAccessController.cardWidth, height: QuickAccessController.cardHeight(for: item))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.white.opacity(0.25), lineWidth: 1))
        .shadow(color: .black.opacity(0.35), radius: 8, y: 3)
        .onHover { inside in
            hovering = inside
            controller.hovering(item, inside)
        }
        .onDrag {
            NSItemProvider(contentsOf: item.fileURL) ?? NSItemProvider()
        }
        .onTapGesture(count: 2) {
            actions?.edit(item)
            controller.remove(item)
        }
        .help(L("끌어서 다른 앱에 놓을 수 있습니다 · 두 번 클릭하면 편집"))
    }

    private func pill(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10).padding(.vertical, 6)
                .frame(minWidth: 84)
                .background(.white.opacity(0.92), in: Capsule())
                .foregroundStyle(.black)
        }
        .buttonStyle(.plain)
    }

    private func corner(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
                .frame(width: 24, height: 24)
                .background(.black.opacity(0.6), in: Circle())
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .help(help)
    }
}
