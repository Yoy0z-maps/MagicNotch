import CryptoKit
import Foundation
import Testing
@testable import MagicNotchCore

private func makeItem(_ text: String, pinned: Bool = false, favorite: Bool = false, at date: Date = Date()) -> ClipboardItem {
    ClipboardItem(
        kind: .text,
        text: text,
        hasPayload: false,
        contentHash: SHA256.hex(Data(text.utf8)),
        byteSize: text.utf8.count,
        createdAt: date,
        isPinned: pinned,
        isFavorite: favorite
    )
}

private func tempDirectory() -> URL {
    FileManager.default.temporaryDirectory.appending(path: "magicnotch-tests-\(UUID().uuidString)", directoryHint: .isDirectory)
}

@Suite struct EncryptionTests {
    @Test func roundTrip() throws {
        let encryptor = Encryptor(key: SymmetricKey(size: .bits256))
        let sealed = try encryptor.seal(Data("안녕하세요".utf8), context: "clipboard_history")
        #expect(sealed.prefix(4) == Encryptor.magic)
        #expect(String(data: sealed, encoding: .utf8)?.contains("안녕") != true)
        let opened = try encryptor.open(sealed, context: "clipboard_history")
        #expect(String(decoding: opened, as: UTF8.self) == "안녕하세요")
    }

    @Test func wrongKeyFails() throws {
        let sealed = try Encryptor(key: SymmetricKey(size: .bits256)).seal(Data("x".utf8), context: "a")
        #expect(throws: EncryptionError.authenticationFailed) {
            try Encryptor(key: SymmetricKey(size: .bits256)).open(sealed, context: "a")
        }
    }

    @Test func wrongContextFails() throws {
        let encryptor = Encryptor(key: SymmetricKey(size: .bits256))
        let sealed = try encryptor.seal(Data("x".utf8), context: "payload:A")
        #expect(throws: EncryptionError.authenticationFailed) {
            try encryptor.open(sealed, context: "payload:B")
        }
    }

    @Test func plainJSONIsRejected() {
        let encryptor = Encryptor(key: SymmetricKey(size: .bits256))
        #expect(throws: EncryptionError.unrecognizedFormat) {
            try encryptor.open(Data(#"{"items":[]}"#.utf8), context: "a")
        }
    }
}

@Suite struct RepositoryTests {
    @Test func historyPayloadTagsRoundTrip() throws {
        let dir = tempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let repo = try ClipboardRepository(directory: dir, encryptor: Encryptor(key: SymmetricKey(size: .bits256)))

        let item = makeItem("hello")
        try repo.saveHistory([item])
        try repo.saveHistory([item]) // 두 번째 저장에서 백업 생성
        #expect(try repo.loadHistory() == [item])
        #expect(FileManager.default.fileExists(atPath: repo.backupURL.path))

        let payload = ClipboardPayload(representations: [.init(type: "public.rtf", data: Data([1, 2, 3]))])
        try repo.savePayload(payload, for: item.id)
        #expect(try repo.loadPayload(for: item.id) == payload)

        try repo.saveTags([item.id: ["work", "memo"]])
        #expect(repo.loadTags()[item.id] == ["work", "memo"])

        try repo.saveRecognizedText([item.id: "영수증 12,000원"])
        #expect(repo.loadRecognizedText()[item.id] == "영수증 12,000원")
    }

    @Test func fallsBackToBackupWhenMainIsCorrupt() throws {
        let dir = tempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let repo = try ClipboardRepository(directory: dir, encryptor: Encryptor(key: SymmetricKey(size: .bits256)))
        let item = makeItem("keep me")
        try repo.saveHistory([item])
        try repo.saveHistory([item])
        try Data("garbage".utf8).write(to: repo.historyURL)
        #expect(try repo.loadHistory() == [item])
    }

    @Test func otherKeyMeansLocked() throws {
        let dir = tempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }
        try ClipboardRepository(directory: dir, encryptor: Encryptor(key: SymmetricKey(size: .bits256)))
            .saveHistory([makeItem("secret")])

        let other = try ClipboardRepository(directory: dir, encryptor: Encryptor(key: SymmetricKey(size: .bits256)))
        #expect(throws: RepositoryError.locked) { try other.loadHistory() }

        let moved = try other.quarantineAll()
        #expect(FileManager.default.fileExists(atPath: moved.appending(path: "clipboard_history.json").path))
        #expect(try other.loadHistory().isEmpty)
    }
}

@Suite struct HistoryTests {
    @Test func duplicateIsBumpedNotAdded() {
        var history = ClipboardHistory(limit: 10)
        let first = makeItem("a", at: Date(timeIntervalSince1970: 1))
        history.insert(first)
        history.insert(makeItem("b", at: Date(timeIntervalSince1970: 2)))
        let result = history.insert(makeItem("a", at: Date(timeIntervalSince1970: 3)))
        #expect(result == .bumped(existing: first.id))
        #expect(history.items.map(\.text) == ["a", "b"])
    }

    @Test func limitKeepsPinnedAndFavorites() {
        var history = ClipboardHistory(limit: 2)
        history.insert(makeItem("pinned", pinned: true, at: Date(timeIntervalSince1970: 1)))
        history.insert(makeItem("fav", favorite: true, at: Date(timeIntervalSince1970: 2)))
        let old = makeItem("old", at: Date(timeIntervalSince1970: 3))
        history.insert(old)
        history.insert(makeItem("mid", at: Date(timeIntervalSince1970: 4)))
        let result = history.insert(makeItem("new", at: Date(timeIntervalSince1970: 5)))
        #expect(result == .inserted(evicted: [old.id]))
        #expect(Set(history.items.compactMap(\.text)) == ["pinned", "fav", "mid", "new"])
    }

    @Test func searchMatchesTagsOCRAndPinsFirst() {
        let receipt = ClipboardItem(kind: .image, text: nil, hasPayload: true, contentHash: "img", byteSize: 10)
        let note = makeItem("회의 메모 내일 3시")
        let pinned = makeItem("고정된 회의 링크", pinned: true)
        let search = ClipboardSearch(tags: [note.id: ["work"]], recognizedText: [receipt.id: "카페 영수증 4,500"])
        let items = [note, receipt, pinned]

        #expect(search.results(in: items, query: "영수증", filter: .all).map(\.id) == [receipt.id])
        #expect(search.results(in: items, query: "#work", filter: .all).map(\.id) == [note.id])
        #expect(search.results(in: items, query: "회의", filter: .all).map(\.id) == [pinned.id, note.id])
        #expect(search.results(in: items, query: "", filter: .tag("work")).map(\.id) == [note.id])
        #expect(search.results(in: items, query: "회의 3시", filter: .all).map(\.id) == [note.id])
    }

    @Test func tagParsing() {
        #expect(parseTags("work, #memo  work,  ") == ["work", "memo"])
    }
}

@Suite struct FilterTests {
    let filter = CaptureFilter()

    @Test func concealedAndTransientAreSkipped() {
        #expect(filter.preflight(types: ["public.utf8-plain-text", "org.nspasteboard.ConcealedType"], sourceBundleID: nil) == .skip(.concealed))
        #expect(filter.preflight(types: ["org.nspasteboard.TransientType"], sourceBundleID: nil) == .skip(.transient))
        #expect(filter.preflight(types: ["public.utf8-plain-text"], sourceBundleID: "com.apple.Passwords") == .skip(.excludedApp))
        #expect(filter.preflight(types: ["public.utf8-plain-text"], sourceBundleID: "com.apple.Safari") == .accept)
    }

    // 가짜 토큰은 접두사를 떼어 적는다: GitHub secret scanning이 진짜 키로 오인하지 않도록
    @Test(arguments: [
        "-----BEGIN OPENSSH PRIVATE KEY-----\nabc",
        "AKIAIOSFODNN7EXAMPLE",
        "token ghp_" + "abcdefghijklmnopqrstuvwxyz0123456789",
        "sk-ant-" + "api03-abcdefghijklmnopqrstuvwxyz",
        "AIza" + "SyA1234567890abcdefghijklmnopqrstuv",
        "xoxb-" + "1234567890-abcdefghij",
    ])
    func secretsAreDetected(_ text: String) {
        #expect(filter.decision(types: ["public.utf8-plain-text"], sourceBundleID: nil, text: text, byteSize: text.utf8.count) == .skip(.secret))
    }

    @Test(arguments: [
        "안녕하세요 내일 봬요",
        "https://github.com/apple/swift",
        "sk-short",
        "let key = AKIA",
    ])
    func normalTextPasses(_ text: String) {
        #expect(filter.decision(types: ["public.utf8-plain-text"], sourceBundleID: nil, text: text, byteSize: text.utf8.count) == .accept)
    }
}

@Suite struct OCRLanguageTests {
    @Test func preferredLanguagesComeFirst() {
        let list = OCRLanguages.ordered(preferred: ["ja-KR", "ko-KR", "en-US"])
        #expect(Array(list.prefix(3)) == ["ja-JP", "ko-KR", "en-US"])
        #expect(Set(list) == Set(OCRLanguages.all))
        #expect(list.count == OCRLanguages.all.count)
    }

    @Test(arguments: [
        ("zh-Hant-TW", "zh-Hant"), ("zh-TW", "zh-Hant"), ("zh-HK", "zh-Hant"),
        ("zh-Hans-CN", "zh-Hans"), ("zh-CN", "zh-Hans"), ("zh", "zh-Hans"),
        ("pt-PT", "pt-BR"), ("de-AT", "de-DE"), ("en-KR", "en-US"),
    ])
    func regionalVariantsMap(_ preferred: String, _ expected: String) {
        #expect(OCRLanguages.ordered(preferred: [preferred]).first == expected)
    }

    @Test func unsupportedPreferredFallsBackAndAvailableFilters() {
        #expect(OCRLanguages.ordered(preferred: ["it-IT"]) == OCRLanguages.all)
        #expect(OCRLanguages.ordered(preferred: ["ru-RU"], available: ["en-US", "ru-RU"]) == ["ru-RU", "en-US"])
    }
}
