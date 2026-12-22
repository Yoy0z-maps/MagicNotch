import AppKit
import SwiftUI

/// 주석 편집기 창
@MainActor
final class EditorWindowController: NSObject, NSWindowDelegate {
    let item: CaptureItem
    var onClose: (() -> Void)?
    private let window: NSWindow
    private let document: AnnotationDocument
    private weak var actions: (any CaptureItemActions)?

    init(item: CaptureItem, settings: CaptureSettings, actions: any CaptureItemActions) {
        self.item = item
        self.actions = actions
        document = AnnotationDocument(base: item.image!, scale: item.scale)
        let visible = (NSScreen.underMouse ?? NSScreen.main)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let size = item.pointSize
        let width = min(max(size.width + 80, 760), visible.width * 0.85)
        let height = min(max(size.height + 170, 520), visible.height * 0.85)
        window = NSWindow(contentRect: NSRect(x: visible.midX - width / 2, y: visible.midY - height / 2, width: width, height: height),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        super.init()
        window.title = item.fileURL.lastPathComponent
        window.titlebarAppearsTransparent = true
        window.minSize = NSSize(width: 720, height: 460)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.collectionBehavior = [.fullScreenPrimary]
        let canvas = EditorCanvasView(document: document)
        canvas.onCopy = { [weak self] in self?.copy() }
        canvas.onSave = { [weak self] in self?.save() }
        let view = EditorView(document: document, canvas: canvas, item: item,
                              copy: { [weak self] in self?.copy() },
                              save: { [weak self] in self?.save() },
                              saveAs: { [weak self] in self?.saveAs() },
                              pin: { [weak self] in self?.pin() })
        window.contentViewController = NSHostingController(rootView: view)
        window.setContentSize(NSSize(width: width, height: height))
    }

    func showWindow() {
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    #if DEBUG
    var debugWindow: NSWindow { window }
    var debugDocument: AnnotationDocument { document }
    #endif

    func close() {
        window.close()
    }

    func windowWillClose(_ notification: Notification) {
        onClose?()
    }

    private func rendered() -> CGImage? {
        AnnotationRenderer.export(document)
    }

    private func copy() {
        guard let image = rendered() else { return }
        CapturePasteboard.copy(image: image, scale: item.scale)
        flash(L("복사했습니다"))
    }

    private func save() {
        guard let image = rendered() else { return }
        actions?.replaceImage(of: item, with: image)
        window.title = item.fileURL.lastPathComponent
        flash(L("저장했습니다"))
    }

    private func saveAs() {
        guard let image = rendered() else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = item.fileURL.lastPathComponent
        panel.allowedContentTypes = [.png, .jpeg]
        guard panel.runModal() == .OK, let url = panel.url,
              let data = ImageEncoder.data(image, scale: item.scale, format: url.pathExtension.lowercased() == "png" ? .png : .jpeg) else { return }
        do {
            try data.write(to: url)
            flash(L("저장했습니다"))
        } catch {
            flash(L("저장하지 못했습니다"))
        }
    }

    private func pin() {
        guard let image = rendered() else { return }
        actions?.pin(image: image, scale: item.scale)
    }

    private func flash(_ text: String) {
        window.subtitle = text
        Task { [weak window] in
            try? await Task.sleep(for: .seconds(2))
            window?.subtitle = ""
        }
    }
}

private struct CanvasRepresentable: NSViewRepresentable {
    let canvas: EditorCanvasView
    let document: AnnotationDocument

    func makeNSView(context: Context) -> EditorCanvasView { canvas }

    func updateNSView(_ view: EditorCanvasView, context: Context) {
        // 바뀐 값을 읽어 두면 바뀔 때마다 다시 그린다
        _ = document.revision
        _ = document.selection
        _ = document.tool
        _ = document.color
        _ = document.width
        view.refresh()
        view.window?.invalidateCursorRects(for: view)
    }
}

private struct EditorView: View {
    @Bindable var document: AnnotationDocument
    let canvas: EditorCanvasView
    let item: CaptureItem
    let copy: () -> Void
    let save: () -> Void
    let saveAs: () -> Void
    let pin: () -> Void
    @State private var showBackground = false

    private static let widths: [(String, CGFloat)] = [("S", 2), ("M", 4), ("L", 7)]

    var body: some View {
        VStack(spacing: 0) {
            toolbar
                .padding(.horizontal, 12)
                .padding(.top, 30)
                .padding(.bottom, 8)
            Divider()
            CanvasRepresentable(canvas: canvas, document: document)
            Divider()
            bottomBar
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
        }
        .onChange(of: document.color) { _, color in applyToSelection { $0.color = color } }
        .onChange(of: document.width) { _, _ in applyToSelection { $0.lineWidth = document.pixelWidth } }
    }

    private func applyToSelection(_ change: (inout Annotation) -> Void) {
        guard let id = document.selection, let index = document.annotations.firstIndex(where: { $0.id == id }) else { return }
        var annotation = document.annotations[index]
        change(&annotation)
        guard annotation != document.annotations[index] else { return }
        document.checkpoint()
        document.annotations[index] = annotation
    }

    private var toolbar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 2) {
                ForEach(AnnotationTool.allCases) { tool in
                    Button {
                        document.tool = tool
                    } label: {
                        Image(systemName: tool.symbol)
                            .font(.system(size: 13, weight: .medium))
                            .frame(width: 28, height: 26)
                            .background(document.tool == tool ? Color.accentColor.opacity(0.25) : .clear,
                                        in: RoundedRectangle(cornerRadius: 6))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(tool.title + " (" + tool.key.uppercased() + ")")
                }
            }

            Divider().frame(height: 22)

            HStack(spacing: 5) {
                ForEach(Array(AnnotationDocument.palette.enumerated()), id: \.offset) { _, color in
                    Button {
                        document.color = color
                    } label: {
                        Circle()
                            .fill(Color(nsColor: color))
                            .frame(width: 16, height: 16)
                            .overlay(Circle().strokeBorder(.primary.opacity(0.3), lineWidth: 1))
                            .overlay(Circle().strokeBorder(Color.accentColor, lineWidth: document.color == color ? 2.5 : 0).padding(-3))
                    }
                    .buttonStyle(.plain)
                }
            }

            Picker("", selection: $document.width) {
                ForEach(Self.widths, id: \.1) { name, width in
                    Text(verbatim: name).tag(width)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 96)
            .help(L("굵기"))

            Divider().frame(height: 22)

            Button { document.undo() } label: { Image(systemName: "arrow.uturn.backward") }
                .disabled(!document.canUndo).help(L("실행 취소 (⌘Z)"))
            Button { document.redo() } label: { Image(systemName: "arrow.uturn.forward") }
                .disabled(!document.canRedo).help(L("다시 실행 (⇧⌘Z)"))

            Spacer()

            Button {
                showBackground.toggle()
            } label: {
                Label(L("배경"), systemImage: "square.on.square.dashed")
            }
            .popover(isPresented: $showBackground, arrowEdge: .bottom) {
                BackgroundControls(document: document)
            }
        }
        .buttonStyle(.borderless)
    }

    private var bottomBar: some View {
        HStack(spacing: 10) {
            let size = document.canvasSize
            Text(verbatim: "\(Int(size.width)) × \(Int(size.height))")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
            Text(L("Shift: 반듯하게 · ⌘ 누른 채 끌기: 옮기기 · Delete: 지우기"))
                .font(.caption)
                .foregroundStyle(.tertiary)
                .lineLimit(1)
            Spacer()
            Button(L("고정하기"), systemImage: "pin", action: pin)
            Button(L("다른 이름으로 저장…"), action: saveAs)
            Button(L("복사"), systemImage: "doc.on.doc", action: copy)
            Button(L("저장"), systemImage: "square.and.arrow.down", action: save)
                .keyboardShortcut(.defaultAction)
        }
        .controlSize(.regular)
    }
}

private struct BackgroundControls: View {
    @Bindable var document: AnnotationDocument

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(L("배경 넣기"), isOn: $document.background.enabled)
                .toggleStyle(.switch)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(36), spacing: 8), count: 4), spacing: 8) {
                ForEach(BackgroundStyle.presets.indices, id: \.self) { index in
                    Button {
                        document.background.preset = index
                        document.background.enabled = true
                    } label: {
                        RoundedRectangle(cornerRadius: 7)
                            .fill(LinearGradient(colors: BackgroundStyle.presets[index].map { Color(nsColor: $0) },
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 36, height: 36)
                            .overlay(RoundedRectangle(cornerRadius: 7)
                                .strokeBorder(Color.accentColor, lineWidth: document.background.preset == index && document.background.enabled ? 3 : 0))
                    }
                    .buttonStyle(.plain)
                }
            }
            Group {
                LabeledContent(L("여백")) {
                    Slider(value: $document.background.padding, in: 16...200)
                }
                LabeledContent(L("둥근 모서리")) {
                    Slider(value: $document.background.cornerRadius, in: 0...32)
                }
                Toggle(L("그림자"), isOn: $document.background.shadow)
            }
            .disabled(!document.background.enabled)
        }
        .padding(16)
        .frame(width: 240)
    }
}
