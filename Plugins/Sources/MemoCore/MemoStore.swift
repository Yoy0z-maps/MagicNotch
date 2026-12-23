import Foundation
import Observation

/// 짧은 메모 하나
public struct Memo: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var text: String
    public var created: Date
    public var updated: Date

    public init(id: UUID = UUID(), text: String, created: Date, updated: Date? = nil) {
        self.id = id
        self.text = text
        self.created = created
        self.updated = updated ?? created
    }
}

/// 메모 목록과 저장. 새 메모와 고친 메모가 맨 위에 온다.
///
/// 저장 위치: ~/Library/Application Support/MagicNotch/Memo/memos.json (이 Mac에만, 본인만 읽을 수 있게 0600)
/// 파일을 읽지 못하면(손상 등) 덮어쓰지 않고 옆에 `memos.json.broken-<시각>`으로 옮겨 둔다.
@MainActor
@Observable
public final class MemoStore {
    public private(set) var memos: [Memo] = []
    public private(set) var isLoaded = false
    /// 방금 지운 메모 (되돌리기)
    public private(set) var lastDeleted: (memo: Memo, index: Int)?

    @ObservationIgnored public let directory: URL?
    @ObservationIgnored private let now: () -> Date
    /// 예시 메모만 보여 줄 때(스토어 그림)는 파일에 쓰지 않는다
    @ObservationIgnored private var persistent: Bool

    public static let fileName = "memos.json"

    public nonisolated static var defaultDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appending(path: "Library/Application Support")
        return base.appending(path: "MagicNotch/Memo", directoryHint: .isDirectory)
    }

    /// - Parameter directory: nil이면 파일에 쓰지 않는다
    public init(directory: URL? = MemoStore.defaultDirectory, now: @escaping () -> Date = Date.init) {
        self.directory = directory
        self.now = now
        persistent = directory != nil
    }

    public var fileURL: URL? { directory?.appending(path: Self.fileName) }

    /// 앞뒤 공백·빈 줄을 뺀 글
    public nonisolated static func normalized(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: 읽기·쓰기

    /// 파일에서 읽는다 (플러그인을 켤 때 한 번). 이미 읽었으면 다시 읽지 않는다.
    public func load() {
        guard !isLoaded else { return }
        isLoaded = true
        guard persistent, let fileURL, FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            memos = try decoder.decode([Memo].self, from: data)
        } catch {
            // 읽지 못한 파일은 지우지 않고 옆으로 옮겨 둔다 (다음 저장 때 덮어쓰지 않도록)
            let stamp = ISO8601DateFormatter().string(from: now()).replacingOccurrences(of: ":", with: "-")
            let aside = fileURL.deletingLastPathComponent().appending(path: "\(Self.fileName).broken-\(stamp)")
            try? FileManager.default.moveItem(at: fileURL, to: aside)
            memos = []
        }
    }

    private func save() {
        guard persistent, let directory, let fileURL else { return }
        let manager = FileManager.default
        do {
            if !manager.fileExists(atPath: directory.path) {
                try manager.createDirectory(at: directory, withIntermediateDirectories: true,
                                            attributes: [.posixPermissions: 0o700])
            }
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(memos).write(to: fileURL, options: [.atomic])
            try manager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: fileURL.path)
        } catch {
            NSLog("Magic Notch Memo: could not save memos: \(error.localizedDescription)")
        }
    }

    // MARK: 고치기

    /// 새 메모. 비어 있으면 넣지 않고 nil
    @discardableResult
    public func add(_ text: String) -> Memo? {
        let text = Self.normalized(text)
        guard !text.isEmpty else { return nil }
        let memo = Memo(text: text, created: now())
        memos.insert(memo, at: 0)
        lastDeleted = nil
        save()
        return memo
    }

    /// 고친 메모는 맨 위로 올린다. 비우면 지운다.
    public func update(_ id: UUID, text: String) {
        guard let index = memos.firstIndex(where: { $0.id == id }) else { return }
        let text = Self.normalized(text)
        guard !text.isEmpty else {
            delete(id)
            return
        }
        guard text != memos[index].text else { return }
        var memo = memos.remove(at: index)
        memo.text = text
        memo.updated = now()
        memos.insert(memo, at: 0)
        save()
    }

    public func delete(_ id: UUID) {
        guard let index = memos.firstIndex(where: { $0.id == id }) else { return }
        lastDeleted = (memos.remove(at: index), index)
        save()
    }

    /// 방금 지운 메모를 원래 자리에 되돌린다
    public func undoDelete() {
        guard let (memo, index) = lastDeleted else { return }
        lastDeleted = nil
        guard !memos.contains(where: { $0.id == memo.id }) else { return }
        memos.insert(memo, at: min(index, memos.count))
        save()
    }

    public func clearUndo() {
        lastDeleted = nil
    }

    public func removeAll() {
        memos.removeAll()
        lastDeleted = nil
        save()
    }

    /// 텍스트 파일로 내보낼 내용 (메모 사이에 빈 줄과 구분선)
    public func exportText(dateFormatter: (Date) -> String) -> String {
        memos.map { "\(dateFormatter($0.updated))\n\($0.text)" }.joined(separator: "\n\n---\n\n") + "\n"
    }

    /// 스토어 그림용 예시 메모 (파일에 쓰지 않는다)
    public func useSamples(_ samples: [(text: String, minutesAgo: Double)]) {
        persistent = false
        isLoaded = true
        let date = now()
        memos = samples.map { Memo(text: $0.text, created: date.addingTimeInterval(-$0.minutesAgo * 60)) }
        lastDeleted = nil
    }
}
