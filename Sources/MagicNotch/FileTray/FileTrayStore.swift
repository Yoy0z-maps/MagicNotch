import AppKit
import Observation

/// 노치에 끌어다 놓은 파일을 잠시 보관하는 트레이.
/// 파일을 옮기지 않고 위치만 기억한다 (원본이 지워지면 트레이에서도 빠진다).
@MainActor
@Observable
final class FileTrayStore {
    struct Item: Codable, Identifiable, Hashable {
        var id = UUID()
        var url: URL
        var addedAt = Date()

        var name: String { url.lastPathComponent }
    }

    private(set) var items: [Item] = []

    @ObservationIgnored private let fileURL: URL

    init(directory: URL = FileTrayStore.defaultDirectory()) {
        fileURL = directory.appending(path: "file_tray.json")
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        load()
    }

    nonisolated static func defaultDirectory() -> URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appending(path: "MagicNotch", directoryHint: .isDirectory)
    }

    func add(_ urls: [URL]) {
        if urls.contains(where: \.isFileURL) {
            NotificationCenter.default.post(name: .magicNotchDidDropToTray, object: nil)
        }
        let existing = Set(items.map(\.url.standardizedFileURL))
        let new = urls
            .filter(\.isFileURL)
            .filter { !existing.contains($0.standardizedFileURL) }
            .map { Item(url: $0) }
        guard !new.isEmpty else { return }
        items.insert(contentsOf: new, at: 0)
        save()
    }

    func remove(_ id: Item.ID) {
        items.removeAll { $0.id == id }
        save()
    }

    func clear() {
        items.removeAll()
        save()
    }

    func open(_ item: Item) {
        NSWorkspace.shared.open(item.url)
    }

    func reveal(_ item: Item) {
        NSWorkspace.shared.activateFileViewerSelecting([item.url])
    }

    func icon(for item: Item) -> NSImage {
        NSWorkspace.shared.icon(forFile: item.url.path)
    }

    /// 사라진 파일 정리
    func pruneMissing() {
        let before = items.count
        items.removeAll { !FileManager.default.fileExists(atPath: $0.url.path) }
        if items.count != before { save() }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([Item].self, from: data)
        else { return }
        items = decoded
        pruneMissing()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
