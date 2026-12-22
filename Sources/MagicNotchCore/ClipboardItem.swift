import Foundation

/// 히스토리 한 줄. 큰 데이터(서식, 이미지)는 `ClipboardPayload`로 따로 저장한다.
public struct ClipboardItem: Codable, Identifiable, Hashable, Sendable {
    public enum Kind: String, Codable, Sendable, CaseIterable {
        case text, richText, image, file
    }

    public let id: UUID
    public var kind: Kind
    /// 검색·미리보기용 평문. 이미지는 nil, 파일은 경로를 줄바꿈으로 이은 값.
    public var text: String?
    public var fileURLs: [URL]
    /// clipboard_payloads/<id>.bin 이 있는지
    public var hasPayload: Bool
    /// 중복 판별용 SHA-256 (hex)
    public var contentHash: String
    public var byteSize: Int
    public var imagePixelWidth: Int?
    public var imagePixelHeight: Int?
    public var createdAt: Date
    public var lastUsedAt: Date
    public var sourceBundleID: String?
    public var sourceAppName: String?
    public var isPinned: Bool
    public var isFavorite: Bool

    public init(
        id: UUID = UUID(),
        kind: Kind,
        text: String?,
        fileURLs: [URL] = [],
        hasPayload: Bool,
        contentHash: String,
        byteSize: Int,
        imagePixelWidth: Int? = nil,
        imagePixelHeight: Int? = nil,
        createdAt: Date = Date(),
        lastUsedAt: Date? = nil,
        sourceBundleID: String? = nil,
        sourceAppName: String? = nil,
        isPinned: Bool = false,
        isFavorite: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.text = text
        self.fileURLs = fileURLs
        self.hasPayload = hasPayload
        self.contentHash = contentHash
        self.byteSize = byteSize
        self.imagePixelWidth = imagePixelWidth
        self.imagePixelHeight = imagePixelHeight
        self.createdAt = createdAt
        self.lastUsedAt = lastUsedAt ?? createdAt
        self.sourceBundleID = sourceBundleID
        self.sourceAppName = sourceAppName
        self.isPinned = isPinned
        self.isFavorite = isFavorite
    }

    /// 목록에 보여줄 한 줄 제목
    public var title: String {
        switch kind {
        case .image:
            if let w = imagePixelWidth, let h = imagePixelHeight { return String(localized: "이미지 \(w)×\(h)") }
            return String(localized: "item.image", defaultValue: "이미지")
        case .file:
            let names = fileURLs.map(\.lastPathComponent)
            if names.count <= 1 { return names.first ?? String(localized: "item.file", defaultValue: "파일") }
            return String(localized: "\(names[0]) 외 \(names.count - 1)개")
        case .text, .richText:
            let collapsed = (text ?? "")
                .split(whereSeparator: \.isNewline)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .first { !$0.isEmpty } ?? ""
            return String(collapsed.prefix(300))
        }
    }

    /// 보호 항목은 개수 제한으로 지워지지 않는다.
    public var isProtected: Bool { isPinned || isFavorite }
}

/// 붙여넣기에 필요한 원본 표현들(타입 → 바이트). 순서를 지킨다.
public struct ClipboardPayload: Codable, Sendable, Equatable {
    public struct Representation: Codable, Sendable, Equatable {
        public var type: String
        public var data: Data
        public init(type: String, data: Data) {
            self.type = type
            self.data = data
        }
    }

    public var representations: [Representation]

    public init(representations: [Representation]) {
        self.representations = representations
    }

    public func data(for type: String) -> Data? {
        representations.first { $0.type == type }?.data
    }

    public var byteSize: Int { representations.reduce(0) { $0 + $1.data.count } }
}
