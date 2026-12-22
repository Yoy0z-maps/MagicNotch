import ArchiveCore
import Foundation
import Testing
@testable import Compress

/// 압축 플러그인의 작업(ArchiveService)을 임시 폴더의 실제 파일로 끝까지 해 본다.
@MainActor
@Suite(.serialized) final class ArchiveServiceTests {
    let root: URL
    let suite: String
    let settings: CompressSettings
    let service: ArchiveService

    init() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "compress-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        suite = "compress-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.set(false, forKey: "compress.revealResult")   // Finder 창을 열지 않는다
        settings = CompressSettings(defaults: defaults)
        service = ArchiveService(settings: settings)
    }

    /// 테스트마다 마지막에 부른다 (임시 폴더와 임시 설정 지우기)
    private func cleanUp() {
        try? FileManager.default.removeItem(at: root)
        UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite)
    }

    private func folder(_ name: String) throws -> URL {
        let url = root.appending(path: name, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func names(in url: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? []).map(\.precomposedStringWithCanonicalMapping).sorted()
    }

    @Test func compressesForWindows() async throws {
        defer { cleanUp() }
        let work = try folder("work")
        let project = work.appending(path: "보고서 2026".decomposedStringWithCanonicalMapping, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        try Data("회의".utf8).write(to: project.appending(path: "회의록.txt".decomposedStringWithCanonicalMapping))
        try Data("x".utf8).write(to: project.appending(path: "a:b.txt"))
        try Data().write(to: project.appending(path: ".DS_Store"))

        service.compress([project])
        await service.waitUntilIdle()

        let zip = work.appending(path: "보고서 2026.zip")
        let made = FileManager.default.fileExists(atPath: zip.path)
        #expect(made)
        let directory = try ZipDirectory(url: zip)
        let entries = directory.entries.map { $0.name(using: .utf8) ?? "?" }.sorted()
        let allUTF8 = directory.entries.allSatisfy(\.isUTF8)
        let allNFC = entries.allSatisfy { $0.unicodeScalars.elementsEqual($0.precomposedStringWithCanonicalMapping.unicodeScalars) }
        let finished = service.lastResult != nil && service.status == nil
        #expect(entries == ["보고서 2026/", "보고서 2026/a_b.txt", "보고서 2026/회의록.txt"])
        #expect(allUTF8)
        #expect(allNFC)
        #expect(finished)
    }

    @Test func extractsKoreanWindowsZip() async throws {
        defer { cleanUp() }
        let source = try folder("source")
        let files = source.appending(path: "자료", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: files, withIntermediateDirectories: true)
        try Data("1".utf8).write(to: files.appending(path: "1분기 실적.xlsx"))
        try Data("2".utf8).write(to: files.appending(path: "사진.jpg"))
        // Windows(한국어)의 압축 프로그램처럼 이름을 CP949로, UTF-8 표시 없이 쓴다
        let out = try folder("downloads")
        let zip = out.appending(path: "자료.zip")
        var options = ZipWriter.Options()
        options.nameEncoding = .korean
        try ZipWriter(options: options).write(sources: [files], to: zip)
        // 유니코드 경로 꼬리표(0x7075)를 지워 진짜 Windows zip처럼 만든다
        var bytes = try Data(contentsOf: zip)
        let tag = Data([0x75, 0x70])
        var cursor = bytes.startIndex
        while let range = bytes.range(of: tag, in: cursor..<bytes.endIndex) {
            bytes.replaceSubrange(range, with: [0xFF, 0xFF]); cursor = range.upperBound
        }
        try bytes.write(to: zip)
        try FileManager.default.removeItem(at: files)

        service.extract([zip])
        await service.waitUntilIdle()

        let extracted = out.appending(path: "자료", directoryHint: .isDirectory)
        let listed = names(in: extracted)
        #expect(listed == ["1분기 실적.xlsx", "사진.jpg"])
        let content = (try? Data(contentsOf: extracted.appending(path: "1분기 실적.xlsx"))) ?? Data()
        #expect(String(decoding: content, as: UTF8.self) == "1")
    }

    @Test func extractsTarGzAndSingleGzip() async throws {
        defer { cleanUp() }
        let work = try folder("tar")
        let inside = work.appending(path: "notes", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: inside, withIntermediateDirectories: true)
        try Data("hello".utf8).write(to: inside.appending(path: "a.txt"))
        let tar = Process()
        tar.executableURL = URL(filePath: "/usr/bin/tar")
        tar.arguments = ["-czf", work.appending(path: "notes.tar.gz").path, "-C", work.path, "notes"]
        try tar.run(); tar.waitUntilExit()
        let gzip = Process()
        gzip.executableURL = URL(filePath: "/usr/bin/gzip")
        gzip.arguments = ["-k", inside.appending(path: "a.txt").path]
        try gzip.run(); gzip.waitUntilExit()
        let out = try folder("tar-out")
        try FileManager.default.moveItem(at: work.appending(path: "notes.tar.gz"), to: out.appending(path: "notes.tar.gz"))
        try FileManager.default.moveItem(at: inside.appending(path: "a.txt.gz"), to: out.appending(path: "a.txt.gz"))

        service.extract([out.appending(path: "notes.tar.gz"), out.appending(path: "a.txt.gz")])
        await service.waitUntilIdle()

        let notes = names(in: out.appending(path: "notes"))
        #expect(notes == ["a.txt"])
        let single = try? String(contentsOf: out.appending(path: "a.txt"), encoding: .utf8)
        #expect(single == "hello")
    }

    @Test func repairsGarbledNames() async throws {
        defer { cleanUp() }
        let work = try folder("garbled")
        // 압축 해제 유틸리티가 CP949 이름을 Mac Roman으로 읽어 만든 이름
        func garble(_ name: String) -> String {
            String(data: ZipNameEncoding.korean.encode(name)!, encoding: .macOSRoman)!
        }
        let dir = work.appending(path: garble("보고서"), directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("1".utf8).write(to: dir.appending(path: garble("1분기 실적") + ".xlsx"))
        try Data("2".utf8).write(to: work.appending(path: "photo.jpg"))

        service.repairNames([work])
        await service.waitUntilIdle()

        let top = names(in: work)
        let inner = names(in: work.appending(path: "보고서"))
        #expect(top == ["photo.jpg", "보고서"])
        #expect(inner == ["1분기 실적.xlsx"])
    }
}
