import AppKit
import CaptureCore
import CoreImage
import Observation

enum AnnotationTool: String, CaseIterable, Identifiable {
    case select, arrow, line, rectangle, ellipse, text, counter, highlight, pixelate, redact

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .select: "cursorarrow"
        case .arrow: "arrow.up.right"
        case .line: "line.diagonal"
        case .rectangle: "rectangle"
        case .ellipse: "circle"
        case .text: "textformat"
        case .counter: "1.circle"
        case .highlight: "highlighter"
        case .pixelate: "mosaic"
        case .redact: "rectangle.fill"
        }
    }

    var title: String {
        switch self {
        case .select: L("선택")
        case .arrow: L("화살표")
        case .line: L("선")
        case .rectangle: L("사각형")
        case .ellipse: L("타원")
        case .text: L("글자")
        case .counter: L("번호")
        case .highlight: L("형광펜")
        case .pixelate: L("흐리게")
        case .redact: L("가리기")
        }
    }

    /// 편집기에서 누르는 글자 단축키
    var key: String {
        switch self {
        case .select: "v"
        case .arrow: "a"
        case .line: "l"
        case .rectangle: "r"
        case .ellipse: "o"
        case .text: "t"
        case .counter: "n"
        case .highlight: "h"
        case .pixelate: "p"
        case .redact: "b"
        }
    }
}

/// 주석 하나. 좌표는 원본 이미지의 픽셀 (왼쪽 위 원점).
struct Annotation: Identifiable, Equatable {
    var id = UUID()
    var tool: AnnotationTool
    var start: CGPoint
    var end: CGPoint
    var color: NSColor
    /// 원본 픽셀 단위 선 굵기
    var lineWidth: CGFloat
    var text = ""
    var number = 0
    /// 형광펜: 마우스가 지나간 점들 (비어 있으면 start→end 직선)
    var points: [CGPoint] = []

    var rect: CGRect { AnnotationGeometry.rect(from: start, to: end) }

    /// 형광펜이 지나가는 점들
    var strokePoints: [CGPoint] { points.isEmpty ? [start, end] : points }

    /// 형광펜 굵기 (원본 픽셀). 글자 한 줄을 덮을 만큼 굵게.
    var markerWidth: CGFloat { max(lineWidth * 4, 12) }

    func offset(by delta: CGSize) -> Annotation {
        var copy = self
        copy.start = CGPoint(x: start.x + delta.width, y: start.y + delta.height)
        copy.end = CGPoint(x: end.x + delta.width, y: end.y + delta.height)
        copy.points = points.map { CGPoint(x: $0.x + delta.width, y: $0.y + delta.height) }
        return copy
    }

    var fontSize: CGFloat { max(14, lineWidth * 5) }

    var counterRadius: CGFloat { max(12, lineWidth * 3.2) }

    func textAttributes() -> [NSAttributedString.Key: Any] {
        let shadow = NSShadow()
        shadow.shadowColor = (color.isLight ? NSColor.black : NSColor.white).withAlphaComponent(0.6)
        shadow.shadowBlurRadius = fontSize * 0.12
        shadow.shadowOffset = .zero
        return [
            .font: NSFont.systemFont(ofSize: fontSize, weight: .bold),
            .foregroundColor: color,
            .shadow: shadow,
        ]
    }

    /// 화면에서 골라 잡을 수 있는 범위 (`tolerance`는 픽셀)
    func hitTest(_ point: CGPoint, tolerance: CGFloat) -> Bool {
        switch tool {
        case .arrow, .line:
            return AnnotationGeometry.distance(from: point, toSegment: start, end) <= tolerance + lineWidth / 2
        case .rectangle, .ellipse:
            let outer = rect.insetBy(dx: -tolerance - lineWidth, dy: -tolerance - lineWidth)
            let inner = rect.insetBy(dx: tolerance + lineWidth, dy: tolerance + lineWidth)
            return outer.contains(point) && (inner.isEmpty || !inner.contains(point))
        case .highlight:
            return AnnotationGeometry.distance(from: point, toPolyline: strokePoints) <= tolerance + markerWidth / 2
        case .pixelate, .redact:
            return rect.insetBy(dx: -tolerance, dy: -tolerance).contains(point)
        case .text:
            return textBounds.insetBy(dx: -tolerance, dy: -tolerance).contains(point)
        case .counter:
            return hypot(point.x - start.x, point.y - start.y) <= counterRadius + tolerance
        case .select:
            return false
        }
    }

    var textBounds: CGRect {
        let size = (text as NSString).size(withAttributes: textAttributes())
        return CGRect(origin: start, size: size)
    }

    var bounds: CGRect {
        switch tool {
        case .text: textBounds
        case .counter: CGRect(x: start.x - counterRadius, y: start.y - counterRadius, width: counterRadius * 2, height: counterRadius * 2)
        case .highlight: AnnotationGeometry.bounds(of: strokePoints).insetBy(dx: -markerWidth / 2, dy: -markerWidth / 2)
        default: rect.insetBy(dx: -lineWidth, dy: -lineWidth)
        }
    }
}

/// 이미지 둘레 배경 (패딩·그라디언트·그림자·둥근 모서리)
struct BackgroundStyle: Equatable {
    static let presets: [[NSColor]] = [
        [NSColor(srgbRed: 1.00, green: 0.60, blue: 0.62, alpha: 1), NSColor(srgbRed: 0.98, green: 0.82, blue: 0.77, alpha: 1)],
        [NSColor(srgbRed: 0.63, green: 0.55, blue: 0.82, alpha: 1), NSColor(srgbRed: 0.98, green: 0.76, blue: 0.92, alpha: 1)],
        [NSColor(srgbRed: 0.52, green: 0.98, blue: 0.69, alpha: 1), NSColor(srgbRed: 0.56, green: 0.83, blue: 0.96, alpha: 1)],
        [NSColor(srgbRed: 0.19, green: 0.81, blue: 0.82, alpha: 1), NSColor(srgbRed: 0.20, green: 0.03, blue: 0.40, alpha: 1)],
        [NSColor(srgbRed: 0.96, green: 0.83, blue: 0.40, alpha: 1), NSColor(srgbRed: 0.99, green: 0.63, blue: 0.52, alpha: 1)],
        [NSColor(srgbRed: 0.06, green: 0.13, blue: 0.15, alpha: 1), NSColor(srgbRed: 0.17, green: 0.33, blue: 0.39, alpha: 1)],
        [NSColor(srgbRed: 0.95, green: 0.95, blue: 0.96, alpha: 1), NSColor(srgbRed: 0.88, green: 0.89, blue: 0.91, alpha: 1)],
        [NSColor(srgbRed: 0.10, green: 0.10, blue: 0.11, alpha: 1), NSColor(srgbRed: 0.18, green: 0.18, blue: 0.20, alpha: 1)],
    ]

    var enabled = false
    var preset = 1
    /// 점 단위 (내보낼 때 배율을 곱한다)
    var padding: CGFloat = 64
    var cornerRadius: CGFloat = 12
    var shadow = true

    var colors: [NSColor] { Self.presets[min(max(preset, 0), Self.presets.count - 1)] }
}

/// 편집 상태
@MainActor
@Observable
final class AnnotationDocument {
    let base: CGImage
    let scale: CGFloat
    /// 흐리게 도구에 쓰는, 미리 모자이크한 원본
    @ObservationIgnored lazy var pixelated: CGImage? = Self.pixelate(base, scale: scale)

    var annotations: [Annotation] = [] { didSet { revision += 1 } }
    var background = BackgroundStyle() { didSet { revision += 1 } }
    var tool: AnnotationTool = .arrow
    var color: NSColor = .systemRed
    /// 점 단위 굵기 (작게·보통·크게)
    var width: CGFloat = 4
    var selection: UUID?
    /// 그리기를 다시 하라는 신호
    var revision = 0

    private var undoStack: [[Annotation]] = []
    private var redoStack: [[Annotation]] = []

    static let palette: [NSColor] = [.systemRed, .systemOrange, .systemYellow, .systemGreen, .systemBlue, .systemPurple, .black, .white]

    init(base: CGImage, scale: CGFloat) {
        self.base = base
        self.scale = scale
    }

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    func checkpoint() {
        undoStack.append(annotations)
        if undoStack.count > 100 { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(annotations)
        annotations = previous
        selection = nil
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(annotations)
        annotations = next
    }

    func deleteSelection() {
        guard let selection else { return }
        checkpoint()
        annotations.removeAll { $0.id == selection }
        self.selection = nil
    }

    var nextCounter: Int { (annotations.filter { $0.tool == .counter }.map(\.number).max() ?? 0) + 1 }

    /// 픽셀 단위 선 굵기
    var pixelWidth: CGFloat { width * scale }

    func annotation(at point: CGPoint) -> Annotation? {
        annotations.reversed().first { $0.hitTest(point, tolerance: 6 * scale) }
    }

    /// 배경 패딩 (픽셀)
    var paddingPixels: CGFloat { background.enabled ? background.padding * scale : 0 }

    /// 배경을 포함한 전체 크기 (픽셀)
    var canvasSize: CGSize {
        CGSize(width: CGFloat(base.width) + paddingPixels * 2, height: CGFloat(base.height) + paddingPixels * 2)
    }

    private static func pixelate(_ image: CGImage, scale: CGFloat) -> CGImage? {
        let input = CIImage(cgImage: image)
        let filter = CIFilter(name: "CIPixellate")
        filter?.setValue(input.clampedToExtent(), forKey: kCIInputImageKey)
        filter?.setValue(max(8, 10 * scale), forKey: kCIInputScaleKey)
        filter?.setValue(CIVector(x: 0, y: 0), forKey: kCIInputCenterKey)
        guard let output = filter?.outputImage?.cropped(to: input.extent) else { return nil }
        return CIContext(options: [.useSoftwareRenderer: false]).createCGImage(output, from: input.extent)
    }
}

/// 문서를 그린다. `context`는 왼쪽 위 원점(뒤집힌) 좌표, 단위는 원본 픽셀.
@MainActor
enum AnnotationRenderer {
    /// 배경 + 이미지 + 주석. 원점은 배경의 왼쪽 위.
    static func drawDocument(_ document: AnnotationDocument, in context: CGContext, selection: UUID? = nil, editingID: UUID? = nil) {
        let padding = document.paddingPixels
        let size = document.canvasSize
        let imageRect = CGRect(x: padding, y: padding, width: CGFloat(document.base.width), height: CGFloat(document.base.height))

        if document.background.enabled {
            let colors = document.background.colors.map(\.cgColor) as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors, locations: [0, 1]) {
                context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: size.width, y: size.height), options: [])
            }
        }

        let radius = document.background.enabled ? document.background.cornerRadius * document.scale : 0
        let clip = CGPath(roundedRect: imageRect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        if document.background.enabled, document.background.shadow {
            context.saveGState()
            context.setShadow(offset: CGSize(width: 0, height: 10 * document.scale), blur: 36 * document.scale,
                              color: NSColor.black.withAlphaComponent(0.45).cgColor)
            context.addPath(clip)
            context.setFillColor(NSColor.black.cgColor)
            context.fillPath()
            context.restoreGState()
        }

        context.saveGState()
        context.addPath(clip)
        context.clip()
        drawImage(document.base, in: imageRect, context: context)
        context.translateBy(x: padding, y: padding)
        for annotation in document.annotations where annotation.id != editingID {
            draw(annotation, document: document, in: context)
        }
        context.restoreGState()

        if let selection, let annotation = document.annotations.first(where: { $0.id == selection }) {
            context.saveGState()
            context.translateBy(x: padding, y: padding)
            let box = annotation.bounds.insetBy(dx: -4 * document.scale, dy: -4 * document.scale)
            context.setStrokeColor(NSColor.controlAccentColor.cgColor)
            context.setLineWidth(1.5 * document.scale)
            context.setLineDash(phase: 0, lengths: [5 * document.scale, 4 * document.scale])
            context.stroke(box)
            context.restoreGState()
        }
    }

    /// 뒤집힌 좌표계에 이미지를 바로 선 모습으로 그린다
    static func drawImage(_ image: CGImage, in rect: CGRect, context: CGContext) {
        context.saveGState()
        context.translateBy(x: rect.minX, y: rect.maxY)
        context.scaleBy(x: 1, y: -1)
        context.draw(image, in: CGRect(origin: .zero, size: rect.size))
        context.restoreGState()
    }

    static func draw(_ a: Annotation, document: AnnotationDocument, in context: CGContext) {
        context.saveGState()
        defer { context.restoreGState() }
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.setStrokeColor(a.color.cgColor)
        context.setFillColor(a.color.cgColor)
        context.setLineWidth(a.lineWidth)

        switch a.tool {
        case .arrow:
            let shaftEnd = AnnotationGeometry.arrowShaftEnd(from: a.start, to: a.end, lineWidth: a.lineWidth)
            outlined(context, width: a.lineWidth, color: a.color) {
                context.move(to: a.start)
                context.addLine(to: shaftEnd)
                context.strokePath()
                let head = AnnotationGeometry.arrowHead(from: a.start, to: a.end, lineWidth: a.lineWidth)
                context.move(to: head[0])
                context.addLine(to: head[1])
                context.addLine(to: head[2])
                context.closePath()
                context.fillPath()
            }
        case .line:
            outlined(context, width: a.lineWidth, color: a.color) {
                context.move(to: a.start)
                context.addLine(to: a.end)
                context.strokePath()
            }
        case .rectangle:
            let r = a.rect
            outlined(context, width: a.lineWidth, color: a.color) {
                context.addPath(CGPath(roundedRect: r, cornerWidth: min(a.lineWidth, r.width / 2), cornerHeight: min(a.lineWidth, r.height / 2), transform: nil))
                context.strokePath()
            }
        case .ellipse:
            outlined(context, width: a.lineWidth, color: a.color) {
                context.strokeEllipse(in: a.rect)
            }
        case .highlight:
            // 마우스가 지나간 길을 굵은 반투명 선 하나로 긋는다 (선이 겹쳐도 한 번만 칠해져 진해지지 않음)
            context.setBlendMode(.multiply)
            context.setStrokeColor(a.color.withAlphaComponent(0.45).cgColor)
            context.setLineWidth(a.markerWidth)
            context.addPath(AnnotationGeometry.smoothPath(through: a.strokePoints))
            context.strokePath()
        case .pixelate:
            if let pixelated = document.pixelated {
                context.clip(to: a.rect)
                drawImage(pixelated, in: CGRect(x: 0, y: 0, width: pixelated.width, height: pixelated.height), context: context)
            }
        case .redact:
            context.setFillColor(NSColor.black.cgColor)
            context.fill(a.rect)
        case .text:
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
            (a.text as NSString).draw(at: a.start, withAttributes: a.textAttributes())
            NSGraphicsContext.restoreGraphicsState()
        case .counter:
            let r = a.counterRadius
            let circle = CGRect(x: a.start.x - r, y: a.start.y - r, width: r * 2, height: r * 2)
            context.setShadow(offset: CGSize(width: 0, height: r * 0.08), blur: r * 0.3, color: NSColor.black.withAlphaComponent(0.35).cgColor)
            context.fillEllipse(in: circle)
            context.setShadow(offset: .zero, blur: 0, color: nil)
            context.setStrokeColor(NSColor.white.cgColor)
            context.setLineWidth(max(2, r * 0.12))
            context.strokeEllipse(in: circle.insetBy(dx: r * 0.06, dy: r * 0.06))
            let label = "\(a.number)" as NSString
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: r * 1.1, weight: .bold),
                .foregroundColor: a.color.isLight ? NSColor.black : NSColor.white,
            ]
            let size = label.size(withAttributes: attributes)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
            label.draw(at: CGPoint(x: a.start.x - size.width / 2, y: a.start.y - size.height / 2), withAttributes: attributes)
            NSGraphicsContext.restoreGraphicsState()
        case .select:
            break
        }
    }

    /// 어떤 배경에서도 보이도록 선 둘레에 얇은 대비 테두리를 먼저 그린다
    private static func outlined(_ context: CGContext, width: CGFloat, color: NSColor, draw: () -> Void) {
        context.saveGState()
        let outline = (color.isLight ? NSColor.black : NSColor.white).withAlphaComponent(0.55)
        context.setStrokeColor(outline.cgColor)
        context.setFillColor(outline.cgColor)
        context.setLineWidth(width + max(2, width * 0.5))
        draw()
        context.restoreGState()
        draw()
    }

    /// 내보내기 (배경 포함 전체)
    static func export(_ document: AnnotationDocument) -> CGImage? {
        let size = document.canvasSize
        let width = Int(size.width.rounded()), height = Int(size.height.rounded())
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)
        drawDocument(document, in: context)
        return context.makeImage()
    }
}

extension NSColor {
    /// 밝은 색인지 (글자·테두리 대비용)
    var isLight: Bool {
        guard let rgb = usingColorSpace(.sRGB) else { return false }
        return 0.299 * rgb.redComponent + 0.587 * rgb.greenComponent + 0.114 * rgb.blueComponent > 0.6
    }
}
