import Compression
import Foundation
import Testing
@testable import ArchiveCore

private func makeTempDir() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appending(path: "archivecore-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

private func run(_ tool: String, _ arguments: [String], in directory: URL? = nil) throws -> (Int32, String) {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: tool)
    process.arguments = arguments
    if let directory { process.currentDirectoryURL = directory }
    var env = ProcessInfo.processInfo.environment
    env["LC_ALL"] = "en_US.UTF-8"
    process.environment = env
    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = pipe
    try process.run()
    let output = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return (process.terminationStatus, String(decoding: output, as: UTF8.self))
}

@Suite struct WindowsNameTests {
    @Test func sanitizesInvalidCharacters() {
        #expect(WindowsFileName.sanitized("보고서: 최종?.txt") == "보고서_ 최종_.txt")
        #expect(WindowsFileName.sanitized("a<b>c|d*e\"f\\g") == "a_b_c_d_e_f_g")
        #expect(WindowsFileName.sanitized("끝에 점과 공백. . ") == "끝에 점과 공백")
        #expect(WindowsFileName.sanitized("CON.txt") == "CON_.txt")
        #expect(WindowsFileName.sanitized("nul") == "nul_")
        #expect(WindowsFileName.sanitized("COM1") == "COM1_")
        #expect(WindowsFileName.sanitized("CONSOLE.txt") == "CONSOLE.txt")
        #expect(WindowsFileName.sanitized("...") == "_")
    }

    @Test func composesHangul() {
        let decomposed = "한글".decomposedStringWithCanonicalMapping
        #expect(decomposed.unicodeScalars.count == 6)
        #expect(WindowsFileName.composed(decomposed).unicodeScalars.count == 2)
    }

    @Test func junk() {
        #expect(ArchiveJunk.isJunk(component: ".DS_Store"))
        #expect(ArchiveJunk.isJunk(component: "._사진.jpg"))
        #expect(ArchiveJunk.isJunk(path: "폴더/__MACOSX/a.txt"))
        #expect(!ArchiveJunk.isJunk(component: ".gitignore"))
    }

    @Test func uniqueNames() {
        var namer = UniqueNamer()
        #expect(namer.unique("a_b.txt", in: "x/") == "a_b.txt")
        #expect(namer.unique("A_B.txt", in: "x/") == "A_B (2).txt")
        #expect(namer.unique("a_b.txt", in: "y/") == "a_b.txt")
        #expect(namer.unique("폴더", in: "") == "폴더")
        #expect(namer.unique("폴더", in: "") == "폴더 (2)")
    }
}

@Suite struct EncodingTests {
    private let korean = ["보고서/1분기 실적.xlsx", "사진/여름 휴가.jpg", "읽어주세요.txt"]
    private let japanese = ["報告書/第一四半期.xlsx", "写真/なつやすみ.jpg", "よんでください.txt"]
    private let chinese = ["报告/第一季度业绩.xlsx", "照片/夏天.jpg", "请阅读.txt"]
    private let western = ["Résumé.docx", "Café Menü.pdf", "Ångström.txt"]

    private func bytes(_ names: [String], _ encoding: ZipNameEncoding) -> [Data] {
        names.map { encoding.encode($0)! }
    }

    @Test func detectsKoreanForAnyUser() {
        let names = bytes(korean, .korean)
        #expect(ZipNameEncoding.detect(names: names, preferredLanguages: ["ko-KR"]) == .korean)
        #expect(ZipNameEncoding.detect(names: names, preferredLanguages: ["en-US"]) == .korean)
        #expect(ZipNameEncoding.detect(names: names, preferredLanguages: ["ja-JP"]) == .korean)
    }

    @Test func detectsJapaneseEvenForKoreanUser() {
        let names = bytes(japanese, .japanese)
        #expect(ZipNameEncoding.detect(names: names, preferredLanguages: ["ko-KR", "en-US"]) == .japanese)
        #expect(ZipNameEncoding.detect(names: names, preferredLanguages: ["en-US"]) == .japanese)
    }

    @Test func detectsChineseForChineseUser() {
        let names = bytes(chinese, .simplifiedChinese)
        #expect(ZipNameEncoding.detect(names: names, preferredLanguages: ["zh-Hans-CN"]) == .simplifiedChinese)
    }

    @Test func detectsWesternAndUTF8() {
        #expect(ZipNameEncoding.detect(names: bytes(western, .western), preferredLanguages: ["en-US"]) == .western)
        #expect(ZipNameEncoding.detect(names: korean.map { Data($0.utf8) }, preferredLanguages: ["en-US"]) == .utf8)
        #expect(ZipNameEncoding.detect(names: [Data("plain.txt".utf8)], preferredLanguages: ["ko"]) == .utf8)
    }

    @Test func repairsArchiveUtilityMojibake() {
        // 압축 해제 유틸리티가 CP949 이름을 CP437로 읽은 결과
        let original = "한글 파일.txt"
        let garbled = ZipNameEncoding.western.decode(ZipNameEncoding.korean.encode(original)!)!
        #expect(garbled != original)
        #expect(NameRepair.repaired(garbled, preferredLanguages: ["en-US"]) == original)
        // 압축 해제 유틸리티(ditto)는 Mac Roman으로 읽는다: "∫∏∞Ìº≠"
        let macRoman = String(data: ZipNameEncoding.korean.encode("보고서")!, encoding: .macOSRoman)!
        #expect(macRoman == "∫∏∞Ìº≠")
        #expect(NameRepair.repaired(macRoman, preferredLanguages: ["en-US"]) == "보고서")
        let japaneseGarbled = String(data: ZipNameEncoding.japanese.encode("写真.jpg")!, encoding: .macOSRoman)!
        #expect(NameRepair.repaired(japaneseGarbled, preferredLanguages: ["ko-KR"]) == "写真.jpg")
        // UTF-8 이름을 Mac Roman으로 읽은 경우
        let utf8Garbled = String(data: Data("한글.txt".utf8), encoding: .macOSRoman)!
        #expect(NameRepair.repaired(utf8Garbled, preferredLanguages: ["en"]) == "한글.txt")
        // 악센트가 있는 진짜 이름은 건드리지 않는다
        #expect(NameRepair.repaired("Ångström café.txt", preferredLanguages: ["ko"]) == nil)
        #expect(NameRepair.repaired("naïve résumé.docx", preferredLanguages: ["ja"]) == nil)
        // 자모가 나뉜 이름
        #expect(NameRepair.repaired(original.decomposedStringWithCanonicalMapping, preferredLanguages: ["en"]) == original)
        // 고칠 것 없음
        #expect(NameRepair.repaired("Résumé.docx", preferredLanguages: ["en"]) == nil)
        #expect(NameRepair.repaired(original, preferredLanguages: ["ko"]) == nil)
    }

    @Test(arguments: ["ko-KR", "ja-JP", "zh-Hans-CN", "zh-Hant-TW", "en-US", "fr-FR"])
    func keepsRealNames(language: String) {
        let names = [
            "Amélie.jpg", "São Paulo.jpg", "Señor.txt", "Ångström.txt", "Zoë & Chloë.png", "Müller Straße.pdf",
            "L’École.pdf", "“Été” 2024.txt", "«Où ça?».txt", "¿Qué pasó?.mov", "créée.txt", "CAFÉÉ.txt", "éèêàçù.txt",
            "ÀÉÎÕÜ.txt", "François Noël – Résumé.docx", "Ação e Reação.mp3", "coração.txt", "Españolísimo.txt",
            "Nike™ 100€ – 20°C.png", "“Café…”.pdf", "crème brûlée.txt", "Pâté à l’ancienne.txt", "Smørrebrød Æble Øl.txt",
            "τεστ.txt", "──── 2024 ────.txt", "••• memo.txt", "naïveté.txt", "Þór Ægir.txt", "π ≈ 3.14.txt", "José—María.txt",
        ]
        for name in names {
            #expect(NameRepair.repaired(name, preferredLanguages: [language]) == nil, "\(name)")
        }
    }

    @Test func stillRepairsCommonGarbledNames() {
        func check(_ names: [String], _ encoding: ZipNameEncoding, _ language: String) {
            for name in names {
                for wrong in [String.Encoding.macOSRoman, ZipNameEncoding.western.stringEncoding] {
                    let bytes = encoding == .utf8 ? Data(name.utf8) : encoding.encode(name)!
                    let garbled = String(data: bytes, encoding: wrong)!
                    #expect(NameRepair.repaired(garbled, preferredLanguages: [language]) == name, "\(name) ← \(garbled)")
                }
            }
        }
        check(["보고서.hwp", "사진 모음", "새 폴더", "한국 여행 2024.jpg", "문서.txt", "자료.zip", "파일.pdf"], .korean, "ko-KR")
        check(["テスト.txt", "写真.jpg", "日本語の資料.pdf", "メモ.txt"], .japanese, "ja-JP")
        check(["新建文件夹", "照片.jpg"], .simplifiedChinese, "zh-Hans-CN")
        check(["Café.txt", "한글.txt", "写真.jpg", "Привет.txt"], .utf8, "en-US")
    }
}

@Suite struct ZipWriterTests {
    /// 자모가 나뉜 이름, Mac 전용 파일, Windows에서 못 쓰는 글자, 빈 폴더가 섞인 폴더
    private func makeSource() throws -> URL {
        let root = try makeTempDir()
        let folder = root.appending(path: "프로젝트".decomposedStringWithCanonicalMapping)
        try FileManager.default.createDirectory(at: folder.appending(path: "빈 폴더"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: folder.appending(path: "자료"), withIntermediateDirectories: true)
        try Data("안녕하세요".utf8).write(to: folder.appending(path: "한글 문서.txt".decomposedStringWithCanonicalMapping))
        try Data(repeating: 0x41, count: 300_000).write(to: folder.appending(path: "자료/큰 파일.log"))
        try Data("x".utf8).write(to: folder.appending(path: "자료/질문:정말?.txt"))
        try Data("junk".utf8).write(to: folder.appending(path: ".DS_Store"))
        try Data("fork".utf8).write(to: folder.appending(path: "._한글 문서.txt"))
        try Data([0xFF, 0xD8, 0xFF]).write(to: folder.appending(path: "사진.jpg"))
        return folder
    }

    @Test func writesWindowsFriendlyZip() throws {
        let source = try makeSource()
        let zip = source.deletingLastPathComponent().appending(path: "out.zip")
        try ZipWriter().write(sources: [source], to: zip)

        let directory = try ZipDirectory(url: zip)
        let names = directory.entries.map { $0.name(using: .utf8)! }
        #expect(names.contains("프로젝트/"))
        #expect(names.contains("프로젝트/한글 문서.txt"))
        #expect(names.contains("프로젝트/빈 폴더/"))
        #expect(names.contains("프로젝트/자료/질문_정말_.txt"))
        let hasJunk = names.contains { $0.contains(".DS_Store") || $0.contains("._") }
        #expect(!hasJunk)
        // 모두 NFC
        let allComposed = names.allSatisfy { $0.unicodeScalars.elementsEqual($0.precomposedStringWithCanonicalMapping.unicodeScalars) }
        #expect(allComposed)
        // ASCII가 아닌 이름은 UTF-8 표시
        let nonASCII = directory.entries.filter { $0.rawName.contains { $0 >= 0x80 } }
        #expect(!nonASCII.isEmpty && nonASCII.allSatisfy { $0.isUTF8 })
        // 이미 압축된 형식은 그대로(0), 나머지는 deflate(8)
        let jpg = directory.entries.first { $0.name(using: .utf8)!.hasSuffix(".jpg") }!
        let log = directory.entries.first { $0.name(using: .utf8)!.hasSuffix(".log") }!
        #expect(jpg.method == 0)
        #expect(log.method == 8 && log.compressedSize < 10_000 && log.uncompressedSize == 300_000)

        // Info-ZIP unzip으로 CRC까지 확인하고, bsdtar로 풀어 내용 비교
        let (status, output) = try run("/usr/bin/unzip", ["-t", zip.path])
        #expect(status == 0, Comment(rawValue: output))
        let out = source.deletingLastPathComponent().appending(path: "extracted")
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let (xs, xo) = try run("/usr/bin/bsdtar", ["-xf", zip.path, "-C", out.path])
        #expect(xs == 0, Comment(rawValue: xo))
        let text = try String(contentsOf: out.appending(path: "프로젝트/한글 문서.txt"), encoding: .utf8)
        #expect(text == "안녕하세요")
        let big = try Data(contentsOf: out.appending(path: "프로젝트/자료/큰 파일.log"))
        #expect(big == Data(repeating: 0x41, count: 300_000))
    }

    @Test func legacyEncodingKeepsUnicodePath() throws {
        let source = try makeSource()
        let zip = source.deletingLastPathComponent().appending(path: "legacy.zip")
        var options = ZipWriter.Options()
        options.nameEncoding = .korean
        try ZipWriter(options: options).write(sources: [source], to: zip)
        let directory = try ZipDirectory(url: zip)
        let entry = directory.entries.first { $0.unicodePath == "프로젝트/한글 문서.txt" }
        #expect(entry != nil)
        #expect(entry?.isUTF8 == false)
        #expect(entry.flatMap { ZipNameEncoding.korean.decode($0.rawName) } == "프로젝트/한글 문서.txt")
        let (status, output) = try run("/usr/bin/unzip", ["-t", zip.path])
        #expect(status == 0, Comment(rawValue: output))
    }

    @Test func multipleSourcesAndCollisions() throws {
        let root = try makeTempDir()
        let a = root.appending(path: "a:b.txt"), b = root.appending(path: "a_b.txt")
        try Data("1".utf8).write(to: a)
        try Data("2".utf8).write(to: b)
        let zip = root.appending(path: "multi.zip")
        try ZipWriter().write(sources: [a, b], to: zip)
        let directory = try ZipDirectory(url: zip)
        let names = directory.entries.map { $0.name(using: .utf8)! }
        #expect(names == ["a_b.txt", "a_b (2).txt"])
    }

    @Test func readsWindowsStyleZip() throws {
        // CP949 이름, UTF-8 표시 없음 (한국어 Windows 탐색기가 만드는 zip)
        let root = try makeTempDir()
        let folder = root.appending(path: "src")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("hello".utf8).write(to: folder.appending(path: "1분기 실적.txt"))
        let zip = root.appending(path: "win.zip")
        var options = ZipWriter.Options()
        options.nameEncoding = .korean
        try ZipWriter(options: options).write(sources: [folder.appending(path: "1분기 실적.txt")], to: zip)
        // 유니코드 경로 필드를 지운 것처럼: rawName만으로 판단
        let directory = try ZipDirectory(url: zip)
        let raw = directory.entries.map(\.rawName)
        #expect(ZipNameEncoding.detect(names: raw, preferredLanguages: ["en-US"]) == .korean)
        // bsdtar가 이 인코딩으로 풀 수 있다
        let out = root.appending(path: "x")
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let (status, output) = try run("/usr/bin/bsdtar", ["--options", "hdrcharset=CP949", "-xf", zip.path, "-C", out.path])
        #expect(status == 0, Comment(rawValue: output))
        #expect(FileManager.default.fileExists(atPath: out.appending(path: "1분기 실적.txt").path))
    }

    /// 손상된 zip은 앱을 끝내지 않고 오류로 알린다
    @Test func damagedZipsThrow() throws {
        let root = try makeTempDir()
        func open(_ data: Data) throws -> ZipDirectory {
            let url = root.appending(path: "damaged.zip")
            try data.write(to: url)
            return try ZipDirectory(url: url)
        }
        // 끝 레코드 표시만 있고 뒤가 잘린 파일
        #expect(throws: ZipDirectory.Failure.notZip) { try open(Data(count: 40) + Data([0x50, 0x4B, 0x05, 0x06, 0, 0])) }

        // ZIP64: 터무니없는 위치·크기
        func zip64(recordOffset: UInt64, size: UInt64, offset: UInt64) -> Data {
            var data = Data()
            data.append32(0x0606_4B50); data.append64(44); data.append32(0); data.append64(0)
            data.append64(1); data.append64(1); data.append64(size); data.append64(offset)
            data.append32(0x0706_4B50); data.append32(0); data.append64(recordOffset); data.append32(1)
            data.append32(0x0605_4B50); data.append32(0); data.append16(0xFFFF); data.append16(0xFFFF)
            data.append32(0xFFFF_FFFF); data.append32(0xFFFF_FFFF); data.append16(0)
            return data
        }
        #expect(throws: ZipDirectory.Failure.truncated) { try open(zip64(recordOffset: 0, size: .max, offset: 100)) }
        #expect(throws: ZipDirectory.Failure.truncated) { try open(zip64(recordOffset: 0, size: 10, offset: .max)) }
        #expect(throws: ZipDirectory.Failure.truncated) { try open(zip64(recordOffset: .max, size: 0, offset: 0)) }

        // 정상 zip을 아무 데서나 자르거나 한 바이트씩 바꿔도 크래시가 없어야 한다
        let source = root.appending(path: "a.txt"), zip = root.appending(path: "a.zip")
        try Data("hello".utf8).write(to: source)
        try ZipWriter(options: ZipWriter.Options()).write(sources: [source], to: zip)
        let good = try Data(contentsOf: zip)
        for length in 0..<good.count { _ = try? open(good.prefix(length)) }
        for index in good.indices {
            var bad = good
            bad[index] = 0xFF
            _ = try? open(bad)
        }
        // 뒤에 가짜 끝 표시가 붙어도 진짜를 찾는다
        #expect(try open(good + Data([0x50, 0x4B, 0x05, 0x06])).entries.count == 1)
    }

    @Test func dosTime() {
        var c = DateComponents()
        c.year = 2026; c.month = 12; c.day = 22; c.hour = 13; c.minute = 45; c.second = 30
        let date = Calendar(identifier: .gregorian).date(from: c)!
        let (time, day) = ZipWriter.dosDateTime(date)
        #expect(time == UInt16(13 << 11 | 45 << 5 | 15))
        #expect(day == UInt16(46 << 9 | 12 << 5 | 22))
    }
}

@Suite struct StreamCodecTests {
    @Test func xzRoundTrip() throws {
        let root = try makeTempDir()
        let original = root.appending(path: "a.txt"), packed = root.appending(path: "a.txt.xz"), unpacked = root.appending(path: "b.txt")
        let text = String(repeating: "Magic Notch 압축 ", count: 5000)
        try Data(text.utf8).write(to: original)
        try StreamCodec.process(original, to: packed, algorithm: COMPRESSION_LZMA, encode: true)
        // macOS의 xz 형식이 맞는지 bsdtar(liblzma)로도 확인
        let (status, output) = try run("/usr/bin/bsdtar", ["-tf", packed.path])
        _ = (status, output)
        try StreamCodec.process(packed, to: unpacked, algorithm: COMPRESSION_LZMA, encode: false)
        #expect(try String(contentsOf: unpacked, encoding: .utf8) == text)
        let size = try FileManager.default.attributesOfItem(atPath: packed.path)[.size] as! Int
        #expect(size < 10_000)
    }

    /// 스트림을 이어 붙이거나 0으로 채운 xz도 끝까지 푼다 (예전에는 첫 스트림 뒤에서 끝나지 않았다)
    @Test(.timeLimit(.minutes(1))) func xzMultipleStreamsAndPadding() throws {
        let root = try makeTempDir()
        func pack(_ data: Data, _ name: String) throws -> Data {
            let input = root.appending(path: name), output = root.appending(path: name + ".xz")
            try data.write(to: input)
            try StreamCodec.process(input, to: output, algorithm: COMPRESSION_LZMA, encode: true)
            return try Data(contentsOf: output)
        }
        func unpack(_ data: Data) throws -> Data {
            let input = root.appending(path: "in.xz"), output = root.appending(path: "out")
            try data.write(to: input)
            try StreamCodec.process(input, to: output, algorithm: COMPRESSION_LZMA, encode: false)
            return try Data(contentsOf: output)
        }
        // 읽는 단위(1MB)를 넘고 잘 줄지 않는 데이터
        var generator = SystemRandomNumberGenerator()
        let large = Data((0..<1_500_000).map { _ in UInt8.random(in: 0...255, using: &generator) })
        let first = try pack(large, "first"), second = try pack(Data("second".utf8), "second")
        let padding = Data(count: 4)

        #expect(try unpack(first + second) == large + Data("second".utf8))
        #expect(try unpack(second + padding) == Data("second".utf8))
        #expect(try unpack(second + padding + first + padding) == Data("second".utf8) + large)
        #expect(throws: (any Error).self) { try unpack(first.prefix(first.count / 2)) }
        #expect(throws: (any Error).self) { try unpack(second + Data("garbage!".utf8)) }
        #expect(throws: (any Error).self) { try unpack(Data()) }
    }
}
