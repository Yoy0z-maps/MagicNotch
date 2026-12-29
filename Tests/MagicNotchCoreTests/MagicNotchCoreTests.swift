import Carbon.HIToolbox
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

    @Test func unreadableFilesAreReportedAndKept() throws {
        let dir = tempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let repo = try ClipboardRepository(directory: dir, encryptor: Encryptor(key: SymmetricKey(size: .bits256)))
        #expect(try repo.loadHistory().isEmpty)   // 저장한 적이 없으면 그냥 빈 히스토리

        let item = makeItem("keep me")
        try repo.savePayload(ClipboardPayload(representations: []), for: item.id)
        try repo.saveHistory([item])
        try repo.saveHistory([item])
        try Data().write(to: repo.historyURL)
        try Data("garbage".utf8).write(to: repo.backupURL)
        #expect(throws: RepositoryError.corrupted) { try repo.loadHistory() }

        let moved = try repo.quarantineAll(prefix: "damaged")
        #expect(moved.lastPathComponent.hasPrefix("damaged-"))
        #expect(FileManager.default.fileExists(atPath: moved.appending(path: "clipboard_payloads/\(item.id.uuidString).bin").path))
        #expect(try repo.loadHistory().isEmpty)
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

@Suite struct PluginCatalogTests {
    private func entry(data: Data, key: Curve25519.Signing.PrivateKey) throws -> PluginCatalog.Entry {
        PluginCatalog.Entry(
            id: "capture", bundleIdentifier: "app.magicnotch.plugin.capture", version: "1.0.0", build: 1,
            minimumAppVersion: "1.0.0", apiVersion: 1, symbol: "camera.viewfinder",
            name: ["en": "Capture", "ko": "캡처", "zh-Hant": "擷取"], summary: ["en": "Screenshots"],
            permissions: ["screenRecording"], url: URL(string: "https://example.com/Capture.zip")!,
            length: data.count, sha256: SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined(),
            edSignature: try key.signature(for: data).base64EncodedString()
        )
    }

    @Test func verifiesSignedPackage() throws {
        let key = Curve25519.Signing.PrivateKey()
        let publicKey = key.publicKey.rawRepresentation.base64EncodedString()
        let data = Data("plugin zip".utf8)
        let good = try entry(data: data, key: key)
        try PluginPackageVerifier.verify(data, entry: good, publicKeyBase64: publicKey)

        var tampered = data
        tampered[0] ^= 1
        #expect(throws: PluginPackageVerifier.Failure.wrongHash) {
            try PluginPackageVerifier.verify(tampered, entry: good, publicKeyBase64: publicKey)
        }
        #expect(throws: PluginPackageVerifier.Failure.wrongLength(expected: data.count, actual: 3)) {
            try PluginPackageVerifier.verify(Data("abc".utf8), entry: good, publicKeyBase64: publicKey)
        }
        // 다른 키로 서명한 패키지는 해시가 맞아도 거부
        let otherKey = Curve25519.Signing.PrivateKey()
        let forged = try entry(data: data, key: otherKey)
        #expect(throws: PluginPackageVerifier.Failure.badSignature) {
            try PluginPackageVerifier.verify(data, entry: forged, publicKeyBase64: publicKey)
        }
    }

    @Test func picksNewestCompatibleVersion() throws {
        let key = Curve25519.Signing.PrivateKey()
        func make(_ id: String, _ version: String, _ build: Int, min: String, api: Int = 1) throws -> PluginCatalog.Entry {
            var e = try entry(data: Data([1]), key: key)
            e.id = id; e.version = version; e.build = build; e.minimumAppVersion = min; e.apiVersion = api
            return e
        }
        let catalog = PluginCatalog(plugins: [
            try make("capture", "1.0.1", 2, min: "1.0.0"),
            try make("memo", "1.0.0", 1, min: "1.2.0"),
            try make("capture", "1.1.0", 3, min: "1.3.0"),
            try make("memo", "1.1.0", 2, min: "1.3.0"),
            try make("keepawake", "1.0.0", 1, min: "1.3.0"),
            try make("future", "2.0.0", 1, min: "1.3.0", api: 2),
        ])
        func pick(_ app: String) -> [String] {
            catalog.compatibleEntries(appVersion: app, apiVersion: 1).map { "\($0.id) \($0.version)" }
        }
        #expect(pick("1.1.0") == ["capture 1.0.1"])
        #expect(pick("1.2.0") == ["capture 1.0.1", "memo 1.0.0"])
        #expect(pick("1.3.0") == ["capture 1.1.0", "memo 1.1.0", "keepawake 1.0.0"])
        // 버전이 같으면 빌드가 높은 쪽
        let rebuilt = PluginCatalog(plugins: [try make("memo", "1.1.0", 2, min: "1.3.0"), try make("memo", "1.1.0", 5, min: "1.3.0")])
        #expect(rebuilt.compatibleEntries(appVersion: "1.3.0", apiVersion: 1).map(\.build) == [5])
    }

    @Test func catalogRoundTripsAndPicksLanguage() throws {
        let key = Curve25519.Signing.PrivateKey()
        let catalog = PluginCatalog(plugins: [try entry(data: Data([1, 2, 3]), key: key)])
        let decoded = try JSONDecoder().decode(PluginCatalog.self, from: JSONEncoder().encode(catalog))
        #expect(decoded == catalog)
        let item = decoded.plugins[0]
        #expect(item.localizedName(preferred: ["ko-KR"]) == "캡처")
        #expect(item.localizedName(preferred: ["zh-Hant-TW"]) == "擷取")
        #expect(item.localizedName(preferred: ["fr-FR"]) == "Capture")
        #expect(item.isCompatible(appVersion: "1.0.0", apiVersion: 1))
        #expect(!item.isCompatible(appVersion: "0.9.9", apiVersion: 1))
        #expect(!item.isCompatible(appVersion: "2.0", apiVersion: 2))
    }

    @Test func comparesVersions() {
        #expect(AppVersion.isVersion("1.0.0", atLeast: "1.0"))
        #expect(AppVersion.isVersion("1.10.0", atLeast: "1.9.3"))
        #expect(!AppVersion.isVersion("1.2", atLeast: "1.2.1"))
        #expect(AppVersion.isVersion("2.0.0-beta", atLeast: "2.0.0"))
    }

    @Test func storeFieldsAreOptional() throws {
        // 1.0 이전 형식(스토어 정보 없음)도 읽는다
        let old = """
        {"formatVersion":1,"plugins":[{"id":"x","bundleIdentifier":"a.b","version":"1.0.0","build":1,
        "minimumAppVersion":"1.0.0","apiVersion":1,"symbol":"star","name":{"en":"X"},"summary":{"en":"S"},
        "permissions":[],"url":"https://example.com/x.zip","length":3,"sha256":"00","edSignature":"AA=="}]}
        """
        let decoded = try JSONDecoder().decode(PluginCatalog.self, from: Data(old.utf8))
        #expect(decoded.plugins[0].description == nil)
        #expect(decoded.plugins[0].screenshots == nil)

        var entry = decoded.plugins[0]
        entry.description = ["en": "Makes **Windows-friendly** zips", "ko": "Windows에서 열리는 zip"]
        entry.keywords = ["keka", "unzip", "압축"]
        entry.fileExtensions = ["zip", "7z"]
        entry.screenshots = [.init(url: URL(string: "https://example.com/a.jpg")!, caption: ["en": "Drop", "ko": "끌어 놓기"])]
        let again = try JSONDecoder().decode(PluginCatalog.self, from: JSONEncoder().encode(PluginCatalog(plugins: [entry])))
        #expect(again.plugins[0] == entry)
        #expect(entry.screenshots?[0].localizedCaption(preferred: ["ko-KR"]) == "끌어 놓기")
        #expect(entry.localizedDescription(preferred: ["fr"]) == "Makes **Windows-friendly** zips")
    }

    @Test func storeSearch() throws {
        var entry = try JSONDecoder().decode(PluginCatalog.self, from: Data("""
        {"formatVersion":1,"plugins":[{"id":"compress","bundleIdentifier":"a.b","version":"1.0.0","build":1,
        "minimumAppVersion":"1.0.0","apiVersion":1,"symbol":"star","name":{"en":"Compress","ko":"압축"},
        "summary":{"en":"Zip files"},"permissions":[],"url":"https://example.com/x.zip","length":3,"sha256":"00","edSignature":"AA=="}]}
        """.utf8)).plugins[0]
        entry.keywords = ["Keka", "unzip"]
        entry.fileExtensions = ["7z", "rar"]
        #expect(entry.matches(""))
        #expect(entry.matches("압축"))
        #expect(entry.matches("KEKA"))
        #expect(entry.matches("zip rar"))
        #expect(!entry.matches("zip screenshot"))
        // 자모가 나뉜 입력(NFD)도 찾는다
        #expect(entry.matches("압축".decomposedStringWithCanonicalMapping))
    }
}

@Suite struct ShortcutRulesTests {
    @Test func needsModifier() {
        #expect(ShortcutRules.check(keyCode: kVK_ANSI_A, modifiers: 0, isFunctionKey: false) == .needsModifier)
        #expect(ShortcutRules.check(keyCode: kVK_ANSI_A, modifiers: shiftKey, isFunctionKey: false) == .needsModifier)
        // 기능 키는 수정키 없이도 된다
        #expect(ShortcutRules.check(keyCode: kVK_F5, modifiers: 0, isFunctionKey: true) == .ok)
    }

    @Test func reserved() {
        #expect(ShortcutRules.check(keyCode: kVK_ANSI_Q, modifiers: cmdKey, isFunctionKey: false) == .reserved)
        #expect(ShortcutRules.check(keyCode: kVK_Tab, modifiers: cmdKey, isFunctionKey: false) == .reserved)
        #expect(ShortcutRules.check(keyCode: kVK_Escape, modifiers: cmdKey | optionKey, isFunctionKey: false) == .reserved)
        // Carbon이 덧붙이는 다른 비트(예: alphaLock)는 무시한다
        #expect(ShortcutRules.check(keyCode: kVK_ANSI_Q, modifiers: cmdKey | alphaLock, isFunctionKey: false) == .reserved)
    }

    @Test func commonAppShortcut() {
        #expect(ShortcutRules.check(keyCode: kVK_ANSI_C, modifiers: cmdKey, isFunctionKey: false) == .commonAppShortcut)
        #expect(ShortcutRules.check(keyCode: kVK_ANSI_V, modifiers: cmdKey | shiftKey, isFunctionKey: false) == .ok)
        #expect(ShortcutRules.check(keyCode: kVK_ANSI_N, modifiers: controlKey | optionKey, isFunctionKey: false) == .ok)
    }
}

@Suite struct TunnelAddressTests {
    @Test func onlyInternetIPv6CountsAsVPN() {
        #expect(!TunnelAddress.isGlobalIPv6(firstByte: 0xFE))   // fe80:: macOS 시스템 터널
        #expect(!TunnelAddress.isGlobalIPv6(firstByte: 0xFD))   // fd28:: Xcode ↔ iPhone 터널
        #expect(!TunnelAddress.isGlobalIPv6(firstByte: 0xFC))
        #expect(TunnelAddress.isGlobalIPv6(firstByte: 0x20))    // 2001::
        #expect(TunnelAddress.isGlobalIPv6(firstByte: 0x2A))    // 2a00::
    }
}

@Suite struct AppLanguageTests {
    @Test(arguments: [("ko-KR", "ko"), ("zh-Hant-TW", "zh-Hant"), ("zh-Hans-KR", "zh-Hans"), ("pt-BR", "pt-BR")])
    func readsStoredChoice(stored: String, expected: String) {
        #expect(AppLanguage.choice(stored: [stored, "en-US"]) == expected)
    }

    @Test func noStoredValueFollowsMac() {
        #expect(AppLanguage.choice(stored: nil) == nil)
        #expect(AppLanguage.choice(stored: []) == nil)
    }

    @Test func choosingKeepsMacLanguagesBehind() {
        let system = ["en-KR", "ko-KR", "zh-Hans-KR"]
        #expect(AppLanguage.order(choosing: "ko", system: system) == ["ko-KR", "en-KR", "zh-Hans-KR"])
        #expect(AppLanguage.order(choosing: "ja", system: system) == ["ja", "en-KR", "ko-KR", "zh-Hans-KR"])
    }

    @Test func everyChoiceResolvesToItself() {
        for (code, _) in AppLanguage.all {
            let order = AppLanguage.order(choosing: code, system: ["en-KR", "ko-KR"])
            #expect(AppLanguage.resolved(order) == code)
            #expect(AppLanguage.choice(stored: order) == code)
        }
    }

    @Test func unsupportedLanguageFallsBackToEnglish() {
        #expect(AppLanguage.resolved(["it-IT"]) == "en")
    }
}
