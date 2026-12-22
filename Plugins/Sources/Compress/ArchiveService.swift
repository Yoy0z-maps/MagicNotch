import AppKit
import ArchiveCore
import Compression
import MagicNotchKit
import Observation
import SwiftUI

/// 압축·압축 풀기·이름 고치기 작업. 한 번에 하나씩 차례로 한다.
@MainActor
@Observable
final class ArchiveService {
    /// 지금 하는 일 ("보고서.zip 만드는 중")
    private(set) var status: String?
    /// 0…1, 모르면 nil
    private(set) var progress: Double?
    /// 마지막 결과 한 줄
    private(set) var lastResult: String?
    var isBusy: Bool { status != nil }

    @ObservationIgnored private let settings: CompressSettings
    @ObservationIgnored weak var host: (any PluginHost)?
    @ObservationIgnored private var chain: Task<Void, Never>?
    @ObservationIgnored private var cancelToken: CancelToken?

    init(settings: CompressSettings) {
        self.settings = settings
    }

    func cancel() { cancelToken?.cancel() }

    /// 차례를 기다리는 작업이 모두 끝날 때까지 (테스트용)
    func waitUntilIdle() async {
        while let current = chain {
            await current.value
            if chain == current { break }
        }
    }

    #if DEBUG
    /// 개발용 예시 그림: 진행 중·끝난 모습
    func debugShow(status: String?, progress: Double?, result: String?) {
        self.status = status
        self.progress = progress
        self.lastResult = result
    }
    #endif

    private func enqueue(_ job: @escaping @MainActor () async -> Void) {
        let previous = chain
        chain = Task { @MainActor in
            await previous?.value
            await job()
        }
    }

    // MARK: 압축

    func compress(_ urls: [URL]) {
        let sources = urls.filter { FileManager.default.fileExists(atPath: $0.path) }
        guard !sources.isEmpty else { return }
        enqueue { await self.runCompress(sources) }
    }

    private func runCompress(_ sources: [URL]) async {
        let options = settings.writerOptions
        let folder = settings.destinationFolder ?? sources[0].deletingLastPathComponent()
        var base: String
        if sources.count == 1 {
            let single = sources[0]
            let isFolder = (try? single.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
            base = isFolder ? single.lastPathComponent : single.deletingPathExtension().lastPathComponent
        } else {
            base = L("압축 파일")
        }
        base = ZipWriter(options: options).archiveName(base)
        let destination = FileNames.unique(base + ".zip", in: folder)
        begin(L("\(destination.lastPathComponent) 만드는 중"), symbol: "archivebox")

        let token = CancelToken()
        cancelToken = token
        let reporter = ProgressReporter { [weak self] fraction in
            Task { @MainActor in self?.update(progress: fraction, symbol: "archivebox") }
        }
        let result: Error? = await Task.detached(priority: .userInitiated) {
            do {
                try ZipWriter(options: options).write(
                    sources: sources, to: destination,
                    progress: { p in reporter.report(p.bytesTotal == 0 ? 1 : Double(p.bytesDone) / Double(p.bytesTotal)) },
                    isCancelled: { token.isCancelled }
                )
                return nil
            } catch {
                return error
            }
        }.value
        cancelToken = nil

        if let result {
            if case ZipWriter.Failure.cancelled = result {
                finish(L("압축을 취소했습니다"), symbol: "xmark.circle", tint: .secondary)
            } else {
                finish(L("압축하지 못했습니다: \(result.localizedDescription)"), symbol: "exclamationmark.triangle.fill", tint: .orange)
            }
            return
        }
        finish(L("\(destination.lastPathComponent)을(를) 만들었습니다"), symbol: "checkmark.circle.fill", tint: .green)
        PluginEvent.post("compress.compressed")
        reveal([destination])
    }

    // MARK: 압축 풀기

    func extract(_ urls: [URL]) {
        for url in urls where FileManager.default.fileExists(atPath: url.path) {
            enqueue { await self.runExtract(url) }
        }
    }

    private func runExtract(_ archive: URL) async {
        guard let kind = ArchiveKind(url: archive) else {
            finish(L("\(archive.lastPathComponent)은(는) 풀 수 없는 형식입니다"), symbol: "questionmark.folder", tint: .orange)
            return
        }
        let folder = settings.destinationFolder ?? archive.deletingLastPathComponent()
        begin(L("\(archive.lastPathComponent) 푸는 중"), symbol: "shippingbox")

        let produced: URL?
        switch kind {
        case .gzip, .bzip2, .xz:
            produced = await extractSingle(archive, kind: kind, into: folder)
        case .archive:
            produced = await extractArchive(archive, into: folder)
        }
        guard let produced else { return }
        if settings.trashArchiveAfterExtract {
            try? FileManager.default.trashItem(at: archive, resultingItemURL: nil)
        }
        finish(L("\(produced.lastPathComponent)(으)로 풀었습니다"), symbol: "checkmark.circle.fill", tint: .green)
        PluginEvent.post("compress.extracted")
        reveal([produced])
    }

    private func extractArchive(_ archive: URL, into folder: URL) async -> URL? {
        var charset: String?
        var needsPassword = false
        // zip이면 이름 인코딩을 직접 정한다 (macOS 기본 도구가 이름을 깨뜨리는 원인)
        if let directory = try? ZipDirectory(url: archive) {
            let legacy = directory.legacyNames
            let encoding = settings.extractEncoding
                ?? ZipNameEncoding.detect(names: legacy, preferredLanguages: Locale.preferredLanguages)
            if encoding != .utf8, legacy.contains(where: { $0.contains { $0 >= 0x80 } }) {
                charset = encoding.iconvName
            }
            needsPassword = directory.isEncrypted
        }
        var passphrase: String?
        if needsPassword {
            guard let entered = askPassword(for: archive) else {
                finish(L("압축 풀기를 취소했습니다"), symbol: "xmark.circle", tint: .secondary)
                return nil
            }
            passphrase = entered
        }

        let base = ArchiveKind.baseName(of: archive)
        let temp = folder.appending(path: ".\(base).magicnotch-\(UUID().uuidString.prefix(8))", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: temp) }
        do {
            try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
        } catch {
            finish(L("이 폴더에 풀 수 없습니다: \(folder.path)"), symbol: "exclamationmark.triangle.fill", tint: .orange)
            return nil
        }

        for attempt in 0..<3 {
            var arguments = ["-x", "-f", archive.path, "-C", temp.path, "--no-same-owner"]
            if let charset { arguments += ["--options", "hdrcharset=\(charset)"] }
            if settings.extractSkipJunk {
                arguments += ["--exclude", "__MACOSX", "--exclude", "._*", "--exclude", ".DS_Store"]
            }
            if let passphrase { arguments += ["--passphrase", passphrase] }
            let (status, message) = await Self.run("/usr/bin/bsdtar", arguments)
            if status == 0 { break }
            let lower = message.lowercased()
            if lower.contains("passphrase") || lower.contains("encrypt") || lower.contains("password"), attempt < 2 {
                guard let entered = askPassword(for: archive, wrong: passphrase != nil) else {
                    finish(L("압축 풀기를 취소했습니다"), symbol: "xmark.circle", tint: .secondary)
                    return nil
                }
                passphrase = entered
                try? FileManager.default.removeItem(at: temp)
                try? FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
                continue
            }
            let line = message.split(separator: "\n").first.map(String.init) ?? ""
            finish(L("풀지 못했습니다: \(line)"), symbol: "exclamationmark.triangle.fill", tint: .orange)
            return nil
        }

        // 맨 위에 항목이 하나면 그대로 꺼내고, 여러 개면 압축 파일 이름의 폴더에 담는다
        let children = (try? FileManager.default.contentsOfDirectory(at: temp, includingPropertiesForKeys: nil)) ?? []
        do {
            if children.count == 1 {
                let target = FileNames.unique(children[0].lastPathComponent, in: folder)
                try FileManager.default.moveItem(at: children[0], to: target)
                return target
            }
            let target = FileNames.unique(base, in: folder)
            try FileManager.default.moveItem(at: temp, to: target)
            return target
        } catch {
            finish(L("풀지 못했습니다: \(error.localizedDescription)"), symbol: "exclamationmark.triangle.fill", tint: .orange)
            return nil
        }
    }

    private func extractSingle(_ archive: URL, kind: ArchiveKind, into folder: URL) async -> URL? {
        let name = archive.deletingPathExtension().lastPathComponent
        let target = FileNames.unique(name.isEmpty ? L("압축 푼 파일") : name, in: folder)
        let ok: Bool = await Task.detached(priority: .userInitiated) {
            switch kind {
            case .xz:
                return (try? StreamCodec.process(archive, to: target, algorithm: COMPRESSION_LZMA, encode: false)) != nil
            default:
                let tool = kind == .gzip ? "/usr/bin/gunzip" : "/usr/bin/bunzip2"
                guard FileManager.default.createFile(atPath: target.path, contents: nil),
                      let out = try? FileHandle(forWritingTo: target) else { return false }
                defer { try? out.close() }
                let process = Process()
                process.executableURL = URL(fileURLWithPath: tool)
                process.arguments = ["-c", archive.path]
                process.standardOutput = out
                process.standardError = FileHandle.nullDevice
                guard (try? process.run()) != nil else { return false }
                process.waitUntilExit()
                return process.terminationStatus == 0
            }
        }.value
        guard ok else {
            try? FileManager.default.removeItem(at: target)
            finish(L("풀지 못했습니다: \(archive.lastPathComponent)"), symbol: "exclamationmark.triangle.fill", tint: .orange)
            return nil
        }
        return target
    }

    private func askPassword(for archive: URL, wrong: Bool = false) -> String? {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = wrong ? L("암호가 맞지 않습니다") : L("암호가 걸린 압축 파일입니다")
        alert.informativeText = L("\(archive.lastPathComponent)의 암호를 입력하세요.")
        let field = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        alert.accessoryView = field
        alert.addButton(withTitle: L("풀기"))
        alert.addButton(withTitle: L("취소"))
        alert.window.initialFirstResponder = field
        guard alert.runModal() == .alertFirstButtonReturn, !field.stringValue.isEmpty else { return nil }
        return field.stringValue
    }

    // MARK: 이름 고치기

    func repairNames(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        enqueue { await self.runRepair(urls) }
    }

    private func runRepair(_ urls: [URL]) async {
        begin(L("파일 이름을 고치는 중"), symbol: "character.textbox")
        let languages = Locale.preferredLanguages
        let renamed: [URL] = await Task.detached(priority: .userInitiated) {
            var results: [URL] = []
            for url in urls {
                // 안쪽부터 고쳐야 바깥 폴더 이름이 바뀌어도 경로가 꼬이지 않는다
                var items = Self.descendants(of: url)
                items.sort { $0.pathComponents.count > $1.pathComponents.count }
                items.append(url)
                for item in items {
                    guard let fixed = NameRepair.repaired(item.lastPathComponent, preferredLanguages: languages) else { continue }
                    if let moved = Self.rename(item, to: fixed) { results.append(moved) }
                }
            }
            return results
        }.value
        if renamed.isEmpty {
            finish(L("고칠 이름이 없습니다"), symbol: "checkmark.circle", tint: .secondary)
        } else {
            finish(L("고친 이름: \(renamed.count)개"), symbol: "checkmark.circle.fill", tint: .green)
            PluginEvent.post("compress.repaired")
            reveal(Array(renamed.suffix(1)))
        }
    }

    /// 폴더 안의 모든 항목 (폴더가 아니면 빈 배열)
    nonisolated static func descendants(of url: URL) -> [URL] {
        guard let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil) else { return [] }
        return enumerator.compactMap { $0 as? URL }
    }

    /// 이름 바꾸기. 정규화만 다른 이름(NFD → NFC)은 APFS가 같은 이름으로 보므로 임시 이름을 거쳐 바꾼다.
    nonisolated static func rename(_ url: URL, to name: String) -> URL? {
        let folder = url.deletingLastPathComponent()
        var target = folder.appending(path: name)
        let sameFile = name.precomposedStringWithCanonicalMapping == url.lastPathComponent.precomposedStringWithCanonicalMapping
        if !sameFile, FileManager.default.fileExists(atPath: target.path) {
            target = FileNames.unique(name, in: folder)
        }
        let temporary = folder.appending(path: ".magicnotch-rename-\(UUID().uuidString)")
        guard Darwin.rename(url.path, temporary.path) == 0 else { return nil }
        guard Darwin.rename(temporary.path, target.path) == 0 else {
            _ = Darwin.rename(temporary.path, url.path)
            return nil
        }
        return target
    }

    // MARK: 진행 표시

    private var lastPeek = Date.distantPast
    private var lastPeekFraction = -1.0

    private func begin(_ text: String, symbol: String) {
        status = text
        progress = nil
        lastPeek = .distantPast
        lastPeekFraction = -1
        host?.showPeek(symbol: symbol, tint: .blue, text: text)
    }

    private func update(progress fraction: Double, symbol: String) {
        guard status != nil else { return }
        progress = fraction
        // 노치 알림은 1.5초마다, 10% 넘게 바뀌었을 때만
        if Date().timeIntervalSince(lastPeek) > 1.5, fraction - lastPeekFraction >= 0.1, fraction < 1 {
            lastPeek = Date()
            lastPeekFraction = fraction
            host?.showPeek(symbol: symbol, tint: .blue, text: "\(Int(fraction * 100))%")
        }
    }

    private func finish(_ text: String, symbol: String, tint: Color) {
        status = nil
        progress = nil
        lastResult = text
        host?.showPeek(symbol: symbol, tint: tint, text: text)
    }

    private func reveal(_ urls: [URL]) {
        guard settings.revealResult, !urls.isEmpty else { return }
        NSWorkspace.shared.activateFileViewerSelecting(urls)
    }

    nonisolated static func run(_ tool: String, _ arguments: [String]) async -> (Int32, String) {
        await Task.detached(priority: .userInitiated) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: tool)
            process.arguments = arguments
            var environment = ProcessInfo.processInfo.environment
            environment["LC_ALL"] = "en_US.UTF-8"   // 이름을 UTF-8로 쓰게 한다
            process.environment = environment
            let pipe = Pipe()
            process.standardError = pipe
            process.standardOutput = FileHandle.nullDevice
            do { try process.run() } catch { return (-1, error.localizedDescription) }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return (process.terminationStatus, String(decoding: data, as: UTF8.self))
        }.value
    }
}

/// 백그라운드 작업 취소 신호
final class CancelToken: @unchecked Sendable {
    private let lock = NSLock()
    private var cancelled = false
    var isCancelled: Bool { lock.withLock { cancelled } }
    func cancel() { lock.withLock { cancelled = true } }
}

/// 진행률을 0.2초에 한 번만 메인 스레드로 넘긴다
final class ProgressReporter: @unchecked Sendable {
    private let lock = NSLock()
    private var last = Date.distantPast
    private let deliver: @Sendable (Double) -> Void

    init(deliver: @escaping @Sendable (Double) -> Void) {
        self.deliver = deliver
    }

    func report(_ fraction: Double) {
        let now = Date()
        let shouldSend = lock.withLock { () -> Bool in
            guard now.timeIntervalSince(last) > 0.2 || fraction >= 1 else { return false }
            last = now
            return true
        }
        if shouldSend { deliver(fraction) }
    }
}
