import AppKit
import CaptureCore

/// 주석을 그리고 고르는 화면. 문서는 원본 픽셀 좌표, 화면에는 맞춰 줄여 보여 준다.
@MainActor
final class EditorCanvasView: NSView, NSTextFieldDelegate {
    let document: AnnotationDocument
    var onCopy: (() -> Void)?
    var onSave: (() -> Void)?

    /// 그리는 중인 도형
    private var draft: Annotation?
    /// 옮기는 중
    private var moveStart: CGPoint?
    private var moved = false
    /// 글자 입력
    private var textField: NSTextField?
    private var textOrigin: CGPoint = .zero
    private var editingTextID: UUID?

    init(document: AnnotationDocument) {
        self.document = document
        super.init(frame: .zero)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // MARK: 좌표

    /// 화면 점 / 원본 픽셀
    private var viewPerPixel: CGFloat {
        let size = document.canvasSize
        let margin: CGFloat = 28
        return min(1 / document.scale,
                   max(0.01, (bounds.width - margin * 2) / size.width),
                   max(0.01, (bounds.height - margin * 2) / size.height))
    }

    private var origin: CGPoint {
        let size = document.canvasSize
        let k = viewPerPixel
        return CGPoint(x: ((bounds.width - size.width * k) / 2).rounded(), y: ((bounds.height - size.height * k) / 2).rounded())
    }

    /// 화면 점 → 이미지 픽셀 (배경 패딩을 뺀 좌표)
    private func imagePoint(_ event: NSEvent) -> CGPoint {
        let p = convert(event.locationInWindow, from: nil)
        let k = viewPerPixel, o = origin, pad = document.paddingPixels
        return CGPoint(x: (p.x - o.x) / k - pad, y: (p.y - o.y) / k - pad)
    }

    private func viewPoint(_ image: CGPoint) -> CGPoint {
        let k = viewPerPixel, o = origin, pad = document.paddingPixels
        return CGPoint(x: (image.x + pad) * k + o.x, y: (image.y + pad) * k + o.y)
    }

    // MARK: 그리기

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        NSColor.windowBackgroundColor.blended(withFraction: 0.35, of: .black)?.setFill()
        bounds.fill()
        // 투명한 배경(창 그림자)이 보이도록 체크무늬
        let k = viewPerPixel, o = origin
        let canvas = CGRect(x: o.x, y: o.y, width: document.canvasSize.width * k, height: document.canvasSize.height * k)
        drawCheckerboard(in: canvas, context: context)

        context.saveGState()
        context.translateBy(x: o.x, y: o.y)
        context.scaleBy(x: k, y: k)
        context.interpolationQuality = .high
        AnnotationRenderer.drawDocument(document, in: context, selection: document.selection, editingID: editingTextID)
        if let draft {
            context.translateBy(x: document.paddingPixels, y: document.paddingPixels)
            AnnotationRenderer.draw(draft, document: document, in: context)
        }
        context.restoreGState()
    }

    private func drawCheckerboard(in rect: CGRect, context: CGContext) {
        context.saveGState()
        context.clip(to: rect)
        NSColor(white: 0.92, alpha: 1).setFill()
        rect.fill()
        NSColor(white: 0.82, alpha: 1).setFill()
        let side: CGFloat = 8
        var y = rect.minY
        var row = 0
        while y < rect.maxY {
            var x = rect.minX + (row % 2 == 0 ? 0 : side)
            while x < rect.maxX {
                CGRect(x: x, y: y, width: side, height: side).fill()
                x += side * 2
            }
            y += side
            row += 1
        }
        context.restoreGState()
    }

    func refresh() {
        needsDisplay = true
        if let field = textField {
            positionTextField(field)
        }
    }

    override func layout() {
        super.layout()
        refresh()
    }

    // MARK: 마우스

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        if textField != nil { commitText() }
        let p = imagePoint(event)
        switch document.tool {
        case .select:
            if let hit = document.annotation(at: p) {
                document.selection = hit.id
                if event.clickCount == 2, hit.tool == .text {
                    beginText(at: hit.start, editing: hit)
                    return
                }
                moveStart = p
                moved = false
            } else {
                document.selection = nil
            }
        case .text:
            if let hit = document.annotation(at: p), hit.tool == .text {
                beginText(at: hit.start, editing: hit)
            } else {
                beginText(at: p, editing: nil)
            }
        case .counter:
            document.checkpoint()
            let counter = Annotation(tool: .counter, start: p, end: p, color: document.color,
                                     lineWidth: document.pixelWidth, number: document.nextCounter)
            document.annotations.append(counter)
            document.selection = counter.id
        default:
            // 다른 도구여도 이미 있는 도형을 ⌘ 누른 채 잡으면 옮긴다
            if event.modifierFlags.contains(.command), let hit = document.annotation(at: p) {
                document.selection = hit.id
                moveStart = p
                moved = false
                return
            }
            document.selection = nil
            draft = Annotation(tool: document.tool, start: p, end: p, color: document.tool == .highlight ? highlightColor : document.color,
                               lineWidth: document.pixelWidth)
            if document.tool == .highlight { draft?.points = [p] }
        }
        needsDisplay = true
    }

    private var highlightColor: NSColor {
        document.color == .black || document.color == .white ? .systemYellow : document.color
    }

    override func mouseDragged(with event: NSEvent) {
        let p = imagePoint(event)
        if let start = moveStart, let id = document.selection, let index = document.annotations.firstIndex(where: { $0.id == id }) {
            if !moved {
                document.checkpoint()
                moved = true
            }
            document.annotations[index] = document.annotations[index].offset(by: CGSize(width: p.x - start.x, height: p.y - start.y))
            moveStart = p
            return
        }
        guard var draft else { return }
        if draft.tool == .highlight {
            // 형광펜은 마우스를 따라 긋는다. Shift를 누르면 시작점에서 곧은 선 (45° 단위).
            if event.modifierFlags.contains(.shift) {
                draft.points = [draft.start, AnnotationGeometry.constrainedLineEnd(from: draft.start, to: p)]
            } else if AnnotationGeometry.shouldAppend(p, after: draft.points.last, minimumStep: 1.5 * document.scale) {
                draft.points.append(p)
            }
            draft.end = draft.points.last ?? p
            self.draft = draft
            needsDisplay = true
            return
        }
        var end = p
        if event.modifierFlags.contains(.shift) {
            switch draft.tool {
            case .arrow, .line: end = AnnotationGeometry.constrainedLineEnd(from: draft.start, to: p)
            case .rectangle, .ellipse, .pixelate, .redact: end = AnnotationGeometry.constrainedSquareEnd(from: draft.start, to: p)
            default: break
            }
        }
        draft.end = end
        self.draft = draft
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        moveStart = nil
        guard let draft else { return }
        self.draft = nil
        let minimum = 3 * document.scale
        let big: Bool = switch draft.tool {
        case .arrow, .line: hypot(draft.end.x - draft.start.x, draft.end.y - draft.start.y) >= minimum
        case .highlight: AnnotationGeometry.length(of: draft.strokePoints) >= minimum
        default: draft.rect.width >= minimum && draft.rect.height >= minimum
        }
        if big {
            document.checkpoint()
            document.annotations.append(draft)
            document.selection = draft.id
        }
        needsDisplay = true
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: document.tool == .select ? .arrow : (document.tool == .text ? .iBeam : .crosshair))
    }

    // MARK: 키

    override func keyDown(with event: NSEvent) {
        if textField != nil { return super.keyDown(with: event) }
        switch event.keyCode {
        case 51, 117: // delete
            document.deleteSelection()
        case 53: // esc
            document.selection = nil
        default:
            let chars = event.charactersIgnoringModifiers?.lowercased() ?? ""
            if event.modifierFlags.intersection([.command, .control, .option]).isEmpty,
               let tool = AnnotationTool.allCases.first(where: { $0.key == chars }) {
                document.tool = tool
                window?.invalidateCursorRects(for: self)
            } else {
                super.keyDown(with: event)
            }
        }
        needsDisplay = true
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.modifierFlags.contains(.command), textField == nil else { return super.performKeyEquivalent(with: event) }
        switch event.charactersIgnoringModifiers?.lowercased() {
        case "z":
            if event.modifierFlags.contains(.shift) { document.redo() } else { document.undo() }
        case "c":
            onCopy?()
        case "s":
            onSave?()
        default:
            return super.performKeyEquivalent(with: event)
        }
        needsDisplay = true
        return true
    }

    // MARK: 글자

    private func beginText(at point: CGPoint, editing: Annotation?) {
        let field = NSTextField(string: editing?.text ?? "")
        field.isBordered = false
        field.drawsBackground = true
        field.backgroundColor = NSColor.black.withAlphaComponent(0.25)
        field.focusRingType = .none
        field.delegate = self
        field.placeholderString = L("글자 입력")
        field.cell?.wraps = false
        field.cell?.isScrollable = true
        textOrigin = point
        editingTextID = editing?.id
        if let editing {
            document.color = editing.color
        }
        textField = field
        addSubview(field)
        positionTextField(field)
        window?.makeFirstResponder(field)
        needsDisplay = true
    }

    private func positionTextField(_ field: NSTextField) {
        let fontSize = max(14, document.pixelWidth * 5)
        field.font = NSFont.systemFont(ofSize: fontSize * viewPerPixel, weight: .bold)
        field.textColor = document.color
        let p = viewPoint(textOrigin)
        let width = max(160, field.attributedStringValue.size().width + 40)
        field.frame = NSRect(x: p.x - 2, y: p.y - 2, width: width, height: fontSize * viewPerPixel * 1.4)
    }

    func controlTextDidChange(_ obj: Notification) {
        if let field = textField { positionTextField(field) }
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        if selector == #selector(NSResponder.insertNewline(_:)) || selector == #selector(NSResponder.cancelOperation(_:)) {
            commitText()
            return true
        }
        return false
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        commitText()
    }

    private func commitText() {
        guard let field = textField else { return }
        textField = nil
        let text = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        field.delegate = nil
        field.removeFromSuperview()
        let editingID = editingTextID
        editingTextID = nil
        document.checkpoint()
        if let editingID, let index = document.annotations.firstIndex(where: { $0.id == editingID }) {
            if text.isEmpty {
                document.annotations.remove(at: index)
            } else {
                document.annotations[index].text = text
                document.annotations[index].color = document.color
                document.annotations[index].lineWidth = document.pixelWidth
            }
        } else if !text.isEmpty {
            var annotation = Annotation(tool: .text, start: textOrigin, end: textOrigin, color: document.color, lineWidth: document.pixelWidth)
            annotation.text = text
            document.annotations.append(annotation)
            document.selection = annotation.id
        }
        window?.makeFirstResponder(self)
        needsDisplay = true
    }
}
