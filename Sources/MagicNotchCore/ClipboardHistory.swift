import Foundation

/// 히스토리의 메모리 상 규칙: 중복 합치기, 개수 제한, 검색.
public struct ClipboardHistory: Sendable {
    /// 최근 사용 순 (0번이 가장 최근)
    public private(set) var items: [ClipboardItem]
    public var limit: Int

    public init(items: [ClipboardItem] = [], limit: Int = 500) {
        self.items = items.sorted { $0.lastUsedAt > $1.lastUsedAt }
        self.limit = max(1, limit)
    }

    public enum InsertResult: Equatable, Sendable {
        /// 새 항목 추가. 개수 제한으로 밀려난 항목 id 목록 포함.
        case inserted(evicted: [UUID])
        /// 같은 내용이 이미 있어서 그 항목을 맨 위로 올림
        case bumped(existing: UUID)
    }

    @discardableResult
    public mutating func insert(_ item: ClipboardItem) -> InsertResult {
        if let index = items.firstIndex(where: { $0.contentHash == item.contentHash }) {
            var existing = items.remove(at: index)
            existing.lastUsedAt = item.lastUsedAt
            existing.sourceBundleID = item.sourceBundleID ?? existing.sourceBundleID
            existing.sourceAppName = item.sourceAppName ?? existing.sourceAppName
            items.insert(existing, at: 0)
            return .bumped(existing: existing.id)
        }
        items.insert(item, at: 0)
        return .inserted(evicted: enforceLimit())
    }

    /// 보호(고정·즐겨찾기)되지 않은 항목이 limit을 넘으면 오래된 것부터 제거
    @discardableResult
    public mutating func enforceLimit() -> [UUID] {
        var evicted: [UUID] = []
        var unprotectedCount = items.lazy.filter { !$0.isProtected }.count
        var index = items.count - 1
        while unprotectedCount > limit, index >= 0 {
            if !items[index].isProtected {
                evicted.append(items.remove(at: index).id)
                unprotectedCount -= 1
            }
            index -= 1
        }
        return evicted
    }

    public mutating func markUsed(_ id: UUID, at date: Date = Date()) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        var item = items.remove(at: index)
        item.lastUsedAt = date
        items.insert(item, at: 0)
    }

    public mutating func update(_ id: UUID, _ change: (inout ClipboardItem) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        change(&items[index])
    }

    @discardableResult
    public mutating func remove(_ id: UUID) -> ClipboardItem? {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return nil }
        return items.remove(at: index)
    }

    /// 보호 항목은 남기고 지운다. 지운 id 반환.
    public mutating func clearUnprotected() -> [UUID] {
        let removed = items.filter { !$0.isProtected }.map(\.id)
        items.removeAll { !$0.isProtected }
        return removed
    }

    public func item(_ id: UUID) -> ClipboardItem? {
        items.first { $0.id == id }
    }
}

// MARK: - 검색

public enum ClipboardFilter: Hashable, Sendable {
    case all
    case pinned
    case favorites
    case kind(ClipboardItem.Kind)
    case tag(String)
}

public struct ClipboardSearch: Sendable {
    public var tags: [UUID: [String]]
    public var recognizedText: [UUID: String]

    public init(tags: [UUID: [String]] = [:], recognizedText: [UUID: String] = [:]) {
        self.tags = tags
        self.recognizedText = recognizedText
    }

    /// 공백으로 나눈 모든 단어가 (본문, 앱 이름, 태그, OCR 글자) 어딘가에 있어야 일치.
    /// 결과는 고정 항목 먼저, 그다음 최근 사용 순.
    public func results(in items: [ClipboardItem], query: String, filter: ClipboardFilter) -> [ClipboardItem] {
        let terms = query
            .lowercased()
            .split(whereSeparator: \.isWhitespace)
            .map(String.init)

        let matched = items.filter { item in
            guard passes(item, filter) else { return false }
            if terms.isEmpty { return true }
            let haystack = searchableText(for: item)
            return terms.allSatisfy { haystack.contains($0) }
        }
        return matched.filter(\.isPinned) + matched.filter { !$0.isPinned }
    }

    private func passes(_ item: ClipboardItem, _ filter: ClipboardFilter) -> Bool {
        switch filter {
        case .all: return true
        case .pinned: return item.isPinned
        case .favorites: return item.isFavorite
        case .kind(let kind): return item.kind == kind
        case .tag(let tag): return tags[item.id]?.contains(tag) ?? false
        }
    }

    private func searchableText(for item: ClipboardItem) -> String {
        var parts: [String] = []
        if let text = item.text { parts.append(text) }
        parts.append(contentsOf: item.fileURLs.map(\.lastPathComponent))
        if let app = item.sourceAppName { parts.append(app) }
        if let itemTags = tags[item.id] { parts.append(contentsOf: itemTags.map { "#\($0)" }) }
        if let ocr = recognizedText[item.id] { parts.append(ocr) }
        return parts.joined(separator: "\n").lowercased()
    }

    /// 모든 태그 (사용 빈도 순)
    public var allTags: [String] {
        var counts: [String: Int] = [:]
        for list in tags.values {
            for tag in list { counts[tag, default: 0] += 1 }
        }
        return counts.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }.map(\.key)
    }
}

/// "a, b, #c" → ["a", "b", "c"] (중복 제거, 순서 유지)
public func parseTags(_ input: String) -> [String] {
    var seen = Set<String>()
    return input
        .split(whereSeparator: { $0 == "," || $0.isWhitespace })
        .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "#")).trimmingCharacters(in: .whitespaces) }
        .filter { !$0.isEmpty && seen.insert($0).inserted }
}
