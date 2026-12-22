import ArchiveCore
import Foundation
import Observation

/// 압축 설정 (UserDefaults 키는 "compress."으로 시작)
@MainActor
@Observable
final class CompressSettings {
    enum Destination: String, CaseIterable { case beside, folder }

    // 압축
    var skipMacJunk: Bool { didSet { set(skipMacJunk, "skipMacJunk") } }
    var composeNames: Bool { didSet { set(composeNames, "composeNames") } }
    var windowsSafeNames: Bool { didSet { set(windowsSafeNames, "windowsSafeNames") } }
    var nameEncoding: ZipNameEncoding { didSet { set(nameEncoding.rawValue, "nameEncoding") } }
    var storeCompressedFormats: Bool { didSet { set(storeCompressedFormats, "storeCompressedFormats") } }
    var destination: Destination { didSet { set(destination.rawValue, "destination") } }
    var destinationFolderPath: String { didSet { set(destinationFolderPath, "destinationFolder") } }

    // 압축 풀기
    /// nil이면 자동
    var extractEncoding: ZipNameEncoding? { didSet { set(extractEncoding?.rawValue ?? "auto", "extractEncoding") } }
    var extractSkipJunk: Bool { didSet { set(extractSkipJunk, "extractSkipJunk") } }
    var trashArchiveAfterExtract: Bool { didSet { set(trashArchiveAfterExtract, "trashArchive") } }
    var revealResult: Bool { didSet { set(revealResult, "revealResult") } }

    @ObservationIgnored private let defaults: UserDefaults

    static var downloadsFolder: URL {
        FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appending(path: "Downloads")
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            "compress.skipMacJunk": true,
            "compress.composeNames": true,
            "compress.windowsSafeNames": true,
            "compress.nameEncoding": ZipNameEncoding.utf8.rawValue,
            "compress.storeCompressedFormats": true,
            "compress.destination": Destination.beside.rawValue,
            "compress.destinationFolder": Self.downloadsFolder.path,
            "compress.extractEncoding": "auto",
            "compress.extractSkipJunk": true,
            "compress.trashArchive": false,
            "compress.revealResult": true,
        ])
        func key(_ name: String) -> String { "compress." + name }
        skipMacJunk = defaults.bool(forKey: key("skipMacJunk"))
        composeNames = defaults.bool(forKey: key("composeNames"))
        windowsSafeNames = defaults.bool(forKey: key("windowsSafeNames"))
        nameEncoding = ZipNameEncoding(rawValue: defaults.string(forKey: key("nameEncoding")) ?? "") ?? .utf8
        storeCompressedFormats = defaults.bool(forKey: key("storeCompressedFormats"))
        destination = Destination(rawValue: defaults.string(forKey: key("destination")) ?? "") ?? .beside
        destinationFolderPath = defaults.string(forKey: key("destinationFolder")) ?? Self.downloadsFolder.path
        extractEncoding = ZipNameEncoding(rawValue: defaults.string(forKey: key("extractEncoding")) ?? "")
        extractSkipJunk = defaults.bool(forKey: key("extractSkipJunk"))
        trashArchiveAfterExtract = defaults.bool(forKey: key("trashArchive"))
        revealResult = defaults.bool(forKey: key("revealResult"))
    }

    private func set(_ value: Any, _ name: String) {
        defaults.set(value, forKey: "compress." + name)
    }

    var writerOptions: ZipWriter.Options {
        var options = ZipWriter.Options()
        options.skipMacJunk = skipMacJunk
        options.composeNames = composeNames
        options.windowsSafeNames = windowsSafeNames
        options.nameEncoding = nameEncoding
        options.storeCompressedFormats = storeCompressedFormats
        return options
    }

    /// 결과를 둘 폴더 (원본 옆이면 nil)
    var destinationFolder: URL? {
        destination == .folder ? URL(fileURLWithPath: destinationFolderPath, isDirectory: true) : nil
    }
}

extension ZipNameEncoding {
    var title: String {
        switch self {
        case .utf8: L("UTF-8 (권장)")
        case .korean: L("한국어 Windows (CP949)")
        case .japanese: L("일본어 Windows (Shift_JIS)")
        case .simplifiedChinese: L("중국어 간체 Windows (GBK)")
        case .traditionalChinese: L("중국어 번체 Windows (Big5)")
        case .western: L("영어·유럽어 Windows (CP437)")
        }
    }
}
