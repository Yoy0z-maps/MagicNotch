import Foundation

public enum RepositoryError: Error, Equatable {
    /// 파일은 있는데 현재 키로 열 수 없음 (다른 Mac에서 옮겨왔거나 키가 지워짐)
    case locked
    /// 파일은 있는데 본 파일도 백업도 읽을 수 없음 (손상됨)
    case corrupted
}

/// ~/Library/Application Support/MagicNotch/ 아래 파일들을 읽고 쓴다.
///
/// - clipboard_history.json          히스토리 (암호화)
/// - clipboard_history.backup.json   직전 저장본 (암호화)
/// - clipboard_payloads/<id>.bin     서식·이미지 원본 (암호화)
/// - clipboard_tags.json             항목별 태그 (암호화)
/// - clipboard-recognized-text.json  이미지 OCR 결과 (암호화)
///
/// 확장자는 .json이지만 내용은 `Encryptor` 형식이라 그냥 열면 읽을 수 없다.
public final class ClipboardRepository: @unchecked Sendable {
    public let directory: URL
    private let encryptor: Encryptor
    private let fileManager = FileManager.default
    private let lock = NSLock()

    public var historyURL: URL { directory.appending(path: "clipboard_history.json") }
    public var backupURL: URL { directory.appending(path: "clipboard_history.backup.json") }
    public var payloadsDirectory: URL { directory.appending(path: "clipboard_payloads", directoryHint: .isDirectory) }
    public var tagsURL: URL { directory.appending(path: "clipboard_tags.json") }
    public var recognizedTextURL: URL { directory.appending(path: "clipboard-recognized-text.json") }

    public static func defaultDirectory() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appending(path: "MagicNotch", directoryHint: .isDirectory)
    }

    public init(directory: URL = ClipboardRepository.defaultDirectory(), encryptor: Encryptor) throws {
        self.directory = directory
        self.encryptor = encryptor
        try fileManager.createDirectory(at: payloadsDirectory, withIntermediateDirectories: true)
        // 다른 사용자가 못 읽게
        try? fileManager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: directory.path)
        try? fileManager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: payloadsDirectory.path)
    }

    // MARK: 히스토리

    private struct HistoryFile: Codable {
        var version: Int = 1
        var items: [ClipboardItem]
    }

    /// 본 파일이 깨졌으면 백업에서 읽는다. 둘 다 현재 키로 못 열면 `.locked`,
    /// 파일이 있는데 하나도 못 읽으면 `.corrupted`. 빈 배열은 저장한 적이 없을 때뿐이다
    /// (빈 배열을 받은 쪽이 남은 페이로드를 지우므로 손상과 구분해야 한다).
    public func loadHistory() throws -> [ClipboardItem] {
        lock.lock(); defer { lock.unlock() }
        var sawLockedFile = false
        var sawDamagedFile = false
        for url in [historyURL, backupURL] where fileManager.fileExists(atPath: url.path) {
            do {
                let file: HistoryFile = try readEncrypted(url, context: "clipboard_history")
                return file.items
            } catch EncryptionError.authenticationFailed {
                sawLockedFile = true
            } catch {
                sawDamagedFile = true
            }
        }
        if sawLockedFile { throw RepositoryError.locked }
        if sawDamagedFile { throw RepositoryError.corrupted }
        return []
    }

    public func saveHistory(_ items: [ClipboardItem]) throws {
        lock.lock(); defer { lock.unlock() }
        if fileManager.fileExists(atPath: historyURL.path) {
            try? fileManager.removeItem(at: backupURL)
            try? fileManager.copyItem(at: historyURL, to: backupURL)
        }
        try writeEncrypted(HistoryFile(items: items), to: historyURL, context: "clipboard_history")
    }

    // MARK: 페이로드

    private func payloadURL(_ id: UUID) -> URL {
        payloadsDirectory.appending(path: "\(id.uuidString).bin")
    }

    public func savePayload(_ payload: ClipboardPayload, for id: UUID) throws {
        try writeEncrypted(payload, to: payloadURL(id), context: "payload:\(id.uuidString)")
    }

    public func loadPayload(for id: UUID) throws -> ClipboardPayload? {
        let url = payloadURL(id)
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        return try readEncrypted(url, context: "payload:\(id.uuidString)")
    }

    public func deletePayload(for id: UUID) {
        try? fileManager.removeItem(at: payloadURL(id))
    }

    /// 히스토리에 없는 페이로드 파일 정리
    public func removeOrphanPayloads(keeping ids: Set<UUID>) {
        guard let files = try? fileManager.contentsOfDirectory(at: payloadsDirectory, includingPropertiesForKeys: nil) else { return }
        for file in files where file.pathExtension == "bin" {
            let name = file.deletingPathExtension().lastPathComponent
            if let id = UUID(uuidString: name), ids.contains(id) { continue }
            try? fileManager.removeItem(at: file)
        }
    }

    // MARK: 태그 / OCR

    public func loadTags() -> [UUID: [String]] {
        loadUUIDMap(tagsURL, context: "clipboard_tags")
    }

    public func saveTags(_ tags: [UUID: [String]]) throws {
        try saveUUIDMap(tags.filter { !$0.value.isEmpty }, to: tagsURL, context: "clipboard_tags")
    }

    public func loadRecognizedText() -> [UUID: String] {
        loadUUIDMap(recognizedTextURL, context: "clipboard_recognized_text")
    }

    public func saveRecognizedText(_ map: [UUID: String]) throws {
        try saveUUIDMap(map, to: recognizedTextURL, context: "clipboard_recognized_text")
    }

    // MARK: 잠긴 파일 격리

    /// 현재 키로 열 수 없거나 손상된 파일들을 `<prefix>-<시각>/` 폴더로 옮겨 보존하고 새로 시작한다.
    /// 키를 되찾으면(키체인 복원 등) 다시 옮겨와서 열 수 있다.
    @discardableResult
    public func quarantineAll(prefix: String = "locked") throws -> URL {
        lock.lock(); defer { lock.unlock() }
        let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
        let target = directory.appending(path: "\(prefix)-\(stamp)", directoryHint: .isDirectory)
        try fileManager.createDirectory(at: target, withIntermediateDirectories: true)
        for url in [historyURL, backupURL, tagsURL, recognizedTextURL, payloadsDirectory]
        where fileManager.fileExists(atPath: url.path) {
            try fileManager.moveItem(at: url, to: target.appending(path: url.lastPathComponent))
        }
        try fileManager.createDirectory(at: payloadsDirectory, withIntermediateDirectories: true)
        return target
    }

    /// 히스토리·페이로드·태그·OCR 전부 삭제
    public func wipe() {
        lock.lock(); defer { lock.unlock() }
        for url in [historyURL, backupURL, tagsURL, recognizedTextURL, payloadsDirectory] {
            try? fileManager.removeItem(at: url)
        }
        try? fileManager.createDirectory(at: payloadsDirectory, withIntermediateDirectories: true)
    }

    // MARK: 내부

    private func loadUUIDMap<V: Codable>(_ url: URL, context: String) -> [UUID: V] {
        guard fileManager.fileExists(atPath: url.path),
              let raw: [String: V] = try? readEncrypted(url, context: context)
        else { return [:] }
        var map: [UUID: V] = [:]
        for (key, value) in raw {
            if let id = UUID(uuidString: key) { map[id] = value }
        }
        return map
    }

    private func saveUUIDMap<V: Codable>(_ map: [UUID: V], to url: URL, context: String) throws {
        let raw = Dictionary(uniqueKeysWithValues: map.map { ($0.key.uuidString, $0.value) })
        try writeEncrypted(raw, to: url, context: context)
    }

    private func readEncrypted<T: Decodable>(_ url: URL, context: String) throws -> T {
        let sealed = try Data(contentsOf: url)
        let plain = try encryptor.open(sealed, context: context)
        return try JSONDecoder().decode(T.self, from: plain)
    }

    private func writeEncrypted<T: Encodable>(_ value: T, to url: URL, context: String) throws {
        let plain = try JSONEncoder().encode(value)
        let sealed = try encryptor.seal(plain, context: context)
        try sealed.write(to: url, options: [.atomic])
        try? fileManager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}
