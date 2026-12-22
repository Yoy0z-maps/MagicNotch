import AppKit
import CryptoKit
import MagicNotchCore
import Vision

/// NSPasteboard 내용을 히스토리 항목으로 읽고, 항목을 다시 NSPasteboard에 쓴다.
enum PasteboardIO {
    struct Snapshot {
        var kind: ClipboardItem.Kind
        var text: String?
        var fileURLs: [URL] = []
        var payload = ClipboardPayload(representations: [])
        var contentHash: String
        var byteSize: Int
        var imagePixelSize: (width: Int, height: Int)?
        /// OCR에 넘길 PNG
        var imageData: Data?
    }

    static let richTypes: [NSPasteboard.PasteboardType] = [.rtf, .html, .rtfd]
    static let imageTypes: [NSPasteboard.PasteboardType] = [.png, .tiff]

    static func read(_ pasteboard: NSPasteboard) -> Snapshot? {
        let types = pasteboard.types ?? []

        // 1) 파일
        if types.contains(.fileURL),
           let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL],
           !urls.isEmpty {
            let joined = urls.map(\.path).joined(separator: "\n")
            return Snapshot(
                kind: .file, text: joined, fileURLs: urls,
                contentHash: hash("file", Data(joined.utf8)), byteSize: joined.utf8.count
            )
        }

        let string = pasteboard.string(forType: .string)
        let hasText = !(string?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)

        // 2) 이미지 (글자 없이 이미지만 있을 때)
        if !hasText, let imageType = imageTypes.first(where: types.contains),
           let raw = pasteboard.data(forType: imageType),
           let rep = NSBitmapImageRep(data: raw),
           let png = imageType == .png ? raw : rep.representation(using: .png, properties: [:]) {
            return Snapshot(
                kind: .image, text: nil,
                payload: ClipboardPayload(representations: [.init(type: NSPasteboard.PasteboardType.png.rawValue, data: png)]),
                contentHash: hash("image", png), byteSize: png.count,
                imagePixelSize: (rep.pixelsWide, rep.pixelsHigh), imageData: png
            )
        }

        // 3) 서식 있는 텍스트 / 4) 일반 텍스트
        guard let string, hasText else { return nil }
        var representations: [ClipboardPayload.Representation] = []
        for type in richTypes where types.contains(type) {
            if let data = pasteboard.data(forType: type) {
                representations.append(.init(type: type.rawValue, data: data))
            }
        }
        let textData = Data(string.utf8)
        // 같은 글자는 서식이 달라도 같은 항목으로 본다.
        let contentHash = hash("text", textData)
        if representations.isEmpty {
            return Snapshot(kind: .text, text: string, contentHash: contentHash, byteSize: textData.count)
        }
        let payload = ClipboardPayload(representations: representations)
        return Snapshot(
            kind: .richText, text: string, payload: payload,
            contentHash: contentHash, byteSize: textData.count + payload.byteSize
        )
    }

    /// 항목을 시스템 클립보드에 쓴다. 쓴 뒤의 changeCount 반환.
    @discardableResult
    static func write(_ item: ClipboardItem, payload: ClipboardPayload?, plainTextOnly: Bool = false, to pasteboard: NSPasteboard = .general) -> Int {
        pasteboard.clearContents()
        switch item.kind {
        case .file:
            pasteboard.writeObjects(item.fileURLs as [NSURL])
        case .image:
            if let png = payload?.data(for: NSPasteboard.PasteboardType.png.rawValue) {
                pasteboard.declareTypes([.png, .tiff], owner: nil)
                pasteboard.setData(png, forType: .png)
                if let tiff = NSImage(data: png)?.tiffRepresentation {
                    pasteboard.setData(tiff, forType: .tiff)
                }
            }
        case .text, .richText:
            let text = item.text ?? ""
            if plainTextOnly || item.kind == .text || payload == nil {
                pasteboard.setString(text, forType: .string)
            } else if let payload {
                let types = payload.representations.map { NSPasteboard.PasteboardType($0.type) } + [.string]
                pasteboard.declareTypes(types, owner: nil)
                for representation in payload.representations {
                    pasteboard.setData(representation.data, forType: .init(representation.type))
                }
                pasteboard.setString(text, forType: .string)
            }
        }
        return pasteboard.changeCount
    }

    private static func hash(_ kind: String, _ data: Data) -> String {
        var hasher = SHA256()
        hasher.update(data: Data(kind.utf8))
        hasher.update(data: data)
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

/// Vision으로 이미지 속 글자 읽기. 앱 화면과 같은 10개 언어를 읽고, 글자에 맞춰 언어를 자동으로 고른다.
/// 모두 이 Mac 안에서 처리하며 이미지는 밖으로 나가지 않는다.
enum TextRecognizer {
    /// Mac의 언어 설정을 앞에 둔 인식 언어 순서 (OCRLanguages)
    private static let languages: [String] = {
        let probe = VNRecognizeTextRequest()
        probe.recognitionLevel = .accurate
        let available = try? probe.supportedRecognitionLanguages()
        return OCRLanguages.ordered(preferred: Locale.preferredLanguages, available: available)
    }()

    static func recognize(_ imageData: Data) async -> String? {
        await Task.detached(priority: .utility) {
            guard let image = NSImage(data: imageData),
                  let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil)
            else { return nil }
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = languages
            request.automaticallyDetectsLanguage = true   // 일본어·중국어·러시아어처럼 다른 글자도 그 언어로 읽는다
            request.usesLanguageCorrection = true
            let handler = VNImageRequestHandler(cgImage: cgImage)
            do {
                try handler.perform([request])
            } catch {
                return nil
            }
            let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            let text = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? nil : text
        }.value
    }
}
