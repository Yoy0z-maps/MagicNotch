import Foundation
import Testing
@testable import MemoCore

@MainActor
@Suite struct MemoStoreTests {
    final class Clock {
        var date = Date(timeIntervalSince1970: 1_800_000_000)
        func advance(_ seconds: TimeInterval) { date = date.addingTimeInterval(seconds) }
    }

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "memo-tests-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    @Test func addTrimsAndPutsNewestFirst() {
        let store = MemoStore(directory: nil)
        #expect(store.add("  \n ") == nil)
        store.add("  first  ")
        store.add("second\n")
        #expect(store.memos.map(\.text) == ["second", "first"])
    }

    @Test func editingMovesToTopAndEmptyDeletes() {
        let clock = Clock()
        let store = MemoStore(directory: nil, now: { clock.date })
        let a = store.add("a")!
        clock.advance(60)
        store.add("b")
        clock.advance(60)
        store.update(a.id, text: "a2")
        #expect(store.memos.map(\.text) == ["a2", "b"])
        #expect(store.memos[0].created == a.created)
        #expect(store.memos[0].updated == clock.date)
        store.update(a.id, text: "   ")
        #expect(store.memos.map(\.text) == ["b"])
    }

    @Test func undoRestoresAtOriginalPlace() {
        let store = MemoStore(directory: nil)
        store.add("c"); store.add("b"); store.add("a")
        let b = store.memos[1]
        store.delete(b.id)
        #expect(store.memos.map(\.text) == ["a", "c"])
        store.undoDelete()
        #expect(store.memos.map(\.text) == ["a", "b", "c"])
        #expect(store.lastDeleted == nil)
    }

    @Test func savesAndLoadsWithPrivatePermissions() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = MemoStore(directory: directory)
        store.load()
        store.add("한국어 메모 ✓")
        store.add("second")
        let file = try #require(store.fileURL)
        let permissions = try FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int
        #expect(permissions == 0o600)

        let reloaded = MemoStore(directory: directory)
        reloaded.load()
        #expect(reloaded.memos.map(\.text) == ["second", "한국어 메모 ✓"])
    }

    @Test func brokenFileIsMovedAsideNotOverwritten() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = directory.appending(path: MemoStore.fileName)
        try Data("not json".utf8).write(to: file)

        let store = MemoStore(directory: directory)
        store.load()
        #expect(store.memos.isEmpty)
        store.add("new")
        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        let aside = try #require(names.first { $0.hasPrefix(MemoStore.fileName + ".broken-") })
        #expect(try String(contentsOf: directory.appending(path: aside), encoding: .utf8) == "not json")
    }

    @Test func samplesAreNeverWritten() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = MemoStore(directory: directory)
        store.useSamples([("sample", 5)])
        store.add("also not saved")
        #expect(store.memos.count == 2)
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }

    @Test func exportJoinsMemos() {
        let store = MemoStore(directory: nil)
        store.add("one"); store.add("two")
        #expect(store.exportText { _ in "D" } == "D\ntwo\n\n---\n\nD\none\n")
    }
}

@Suite struct MemoTextTests {
    @Test func appendsWithSpaces() {
        #expect(MemoText.appending("우유 사기", to: "") == "우유 사기")
        #expect(MemoText.appending("우유 사기", to: "장보기:") == "장보기: 우유 사기")
        #expect(MemoText.appending("buy milk", to: "todo ") == "todo buy milk")
        #expect(MemoText.appending("  ", to: "todo") == "todo")
    }

    @Test func joinsChineseAndJapaneseWithoutSpaces() {
        #expect(MemoText.appending("牛乳を買う", to: "明日、") == "明日、牛乳を買う")
        #expect(MemoText.appending("买牛奶", to: "明天") == "明天买牛奶")
        #expect(MemoText.appending("milk", to: "明天") == "明天 milk")
    }
}
