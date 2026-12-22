import Compression
import Foundation

/// Windows에서 문제 없이 열리는 zip을 만든다.
/// - 이름: UTF-8(표시 비트 11)로, 한글 자모를 합치고(NFC), Windows에서 쓸 수 없는 글자를 바꾼다.
///   옛 Windows 탐색기용으로 지역 인코딩(CP949 등)을 고르면 그 인코딩으로 쓰고 UTF-8 이름은 확장 필드(0x7075)에 함께 넣는다.
/// - .DS_Store, ._파일, __MACOSX 같은 Mac 전용 파일과 리소스 포크·확장 속성을 넣지 않는다.
/// - 4GB가 넘는 파일과 65,535개가 넘는 항목은 ZIP64로 쓴다.
public final class ZipWriter {
    public struct Options: Sendable {
        public var skipMacJunk = true
        public var composeNames = true            // NFC
        public var windowsSafeNames = true
        public var nameEncoding: ZipNameEncoding = .utf8
        /// 이미 압축된 형식(사진·동영상·압축 파일)은 그대로 담는다 (시간만 걸리고 줄지 않음)
        public var storeCompressedFormats = true

        public init() {}
    }

    public struct Progress: Sendable {
        public var bytesDone: UInt64
        public var bytesTotal: UInt64
        public var currentName: String
    }

    public enum Failure: Error {
        case cancelled
        case cannotCreate(URL)
        case compression
    }

    /// 담을 항목 하나
    struct Item {
        var source: URL
        var path: String          // zip 안 경로 (폴더는 "/"로 끝)
        var isDirectory: Bool
        var size: UInt64
        var modified: Date
        var permissions: UInt16
    }

    static let storedExtensions: Set<String> = [
        "jpg", "jpeg", "png", "gif", "heic", "heif", "webp", "avif", "mp4", "mov", "m4v", "mkv", "avi", "webm",
        "mp3", "m4a", "aac", "ogg", "opus", "flac", "zip", "7z", "rar", "gz", "tgz", "bz2", "xz", "zst", "dmg",
        "pdf", "docx", "xlsx", "pptx", "hwpx", "jar", "apk", "ipa", "epub", "woff", "woff2",
    ]

    public let options: Options

    public init(options: Options = Options()) {
        self.options = options
    }

    /// 여러 파일·폴더를 하나의 zip으로. 폴더는 이름을 포함해 담고(Finder의 "압축"과 같음), 여러 개면 모두 맨 위에 둔다.
    public func write(sources: [URL], to destination: URL,
                      progress: ((Progress) -> Void)? = nil, isCancelled: (() -> Bool)? = nil) throws {
        let items = try collect(sources)
        let total = items.reduce(0) { $0 + $1.size }
        guard FileManager.default.createFile(atPath: destination.path, contents: nil) else {
            throw Failure.cannotCreate(destination)
        }
        let out = try FileHandle(forWritingTo: destination)
        var succeeded = false
        defer {
            try? out.close()
            if !succeeded { try? FileManager.default.removeItem(at: destination) }
        }

        var central = Data()
        var offset: UInt64 = 0
        var done: UInt64 = 0
        for item in items {
            if isCancelled?() == true { throw Failure.cancelled }
            let entry = try writeEntry(item, to: out, at: offset) { bytes in
                done += bytes
                progress?(Progress(bytesDone: done, bytesTotal: total, currentName: item.path))
                return isCancelled?() != true
            }
            central.append(entry.centralRecord)
            offset = try out.offset()
        }
        let cdOffset = offset
        try out.write(contentsOf: central)
        let cdSize = UInt64(central.count)
        let count = UInt64(items.count)
        var end = Data()
        if count >= 0xFFFF || cdOffset >= 0xFFFF_FFFF || cdSize >= 0xFFFF_FFFF {
            let zip64EndOffset = cdOffset + cdSize
            end.append32(0x0606_4B50); end.append64(44)
            end.append16(0x031E); end.append16(45); end.append32(0); end.append32(0)
            end.append64(count); end.append64(count); end.append64(cdSize); end.append64(cdOffset)
            end.append32(0x0706_4B50); end.append32(0); end.append64(zip64EndOffset); end.append32(1)
        }
        end.append32(0x0605_4B50); end.append16(0); end.append16(0)
        end.append16(UInt16(min(count, 0xFFFF))); end.append16(UInt16(min(count, 0xFFFF)))
        end.append32(UInt32(min(cdSize, 0xFFFF_FFFF))); end.append32(UInt32(min(cdOffset, 0xFFFF_FFFF)))
        end.append16(0)
        try out.write(contentsOf: end)
        succeeded = true
    }

    // MARK: 항목 모으기

    func collect(_ sources: [URL]) throws -> [Item] {
        var items: [Item] = []
        var namer = UniqueNamer()
        for source in sources {
            let top = archiveName(source.lastPathComponent)
            if options.skipMacJunk, ArchiveJunk.isJunk(component: source.lastPathComponent) { continue }
            let topName = namer.unique(top, in: "")
            let values = try source.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
            if values.isDirectory == true, values.isSymbolicLink != true {
                items.append(try item(source, path: topName + "/", isDirectory: true))
                try walk(source, prefix: topName + "/", into: &items, namer: &namer)
            } else if let file = try fileItem(source, path: topName) {
                items.append(file)
            }
        }
        return items
    }

    private func walk(_ folder: URL, prefix: String, into items: inout [Item], namer: inout UniqueNamer) throws {
        let children = try FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey], options: []
        ).sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        for child in children {
            if options.skipMacJunk, ArchiveJunk.isJunk(component: child.lastPathComponent) { continue }
            let name = namer.unique(archiveName(child.lastPathComponent), in: prefix)
            let values = try child.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
            if values.isDirectory == true, values.isSymbolicLink != true {
                items.append(try item(child, path: prefix + name + "/", isDirectory: true))
                try walk(child, prefix: prefix + name + "/", into: &items, namer: &namer)
            } else if let file = try fileItem(child, path: prefix + name) {
                items.append(file)
            }
        }
    }

    /// 심볼릭 링크는 가리키는 파일의 내용을 담는다 (Windows에는 링크가 없다). 폴더를 가리키거나 끊긴 링크는 뺀다.
    private func fileItem(_ url: URL, path: String) throws -> Item? {
        let resolved = url.resolvingSymlinksInPath()
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: resolved.path, isDirectory: &isDirectory), !isDirectory.boolValue else {
            return nil
        }
        return try item(resolved, path: path, isDirectory: false)
    }

    private func item(_ url: URL, path: String, isDirectory: Bool) throws -> Item {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        let size = isDirectory ? 0 : (attributes[.size] as? NSNumber)?.uint64Value ?? 0
        let modified = attributes[.modificationDate] as? Date ?? Date()
        let permissions = (attributes[.posixPermissions] as? NSNumber)?.uint16Value ?? (isDirectory ? 0o755 : 0o644)
        return Item(source: url, path: path, isDirectory: isDirectory, size: size, modified: modified, permissions: permissions)
    }

    public func archiveName(_ component: String) -> String {
        var name = component
        if options.composeNames { name = WindowsFileName.composed(name) }
        if options.windowsSafeNames { name = WindowsFileName.sanitized(name) }
        return name
    }

    // MARK: 쓰기

    private struct Written {
        var centralRecord: Data
    }

    private func encodedName(_ path: String) -> (bytes: Data, utf8Flag: Bool, unicodeExtra: Data?) {
        let utf8 = Data(path.utf8)
        let isASCII = !utf8.contains { $0 >= 0x80 }
        if isASCII { return (utf8, false, nil) }
        if options.nameEncoding != .utf8, let legacy = options.nameEncoding.encode(path) {
            var extra = Data()
            extra.append16(0x7075); extra.append16(UInt16(5 + utf8.count))
            extra.append(1); extra.append32(CRC32.checksum(legacy)); extra.append(utf8)
            return (legacy, false, extra)
        }
        return (utf8, true, nil)
    }

    private func writeEntry(_ item: Item, to out: FileHandle, at offset: UInt64,
                            onBytes: (UInt64) -> Bool) throws -> Written {
        let (nameBytes, utf8Flag, unicodeExtra) = encodedName(item.path)
        let ext = (item.path as NSString).pathExtension.lowercased()
        let method: UInt16 = item.isDirectory || item.size == 0 || (options.storeCompressedFormats && Self.storedExtensions.contains(ext)) ? 0 : 8
        let zip64 = item.size >= 0xFFFF_0000
        let flags: UInt16 = utf8Flag ? 0x0800 : 0
        let (dosTime, dosDate) = Self.dosDateTime(item.modified)
        let versionNeeded: UInt16 = zip64 ? 45 : (method == 8 ? 20 : (item.isDirectory ? 20 : 10))

        var timestamp = Data()   // 확장 시각 (UT): 수정 시각
        timestamp.append16(0x5455); timestamp.append16(5); timestamp.append(1)
        timestamp.append32(UInt32(clamping: Int64(item.modified.timeIntervalSince1970)))

        var localExtra = Data()
        if zip64 {
            localExtra.append16(0x0001); localExtra.append16(16); localExtra.append64(0); localExtra.append64(0)
        }
        localExtra.append(timestamp)
        if let unicodeExtra { localExtra.append(unicodeExtra) }

        var local = Data()
        local.append32(0x0403_4B50)
        local.append16(versionNeeded); local.append16(flags); local.append16(method)
        local.append16(dosTime); local.append16(dosDate)
        local.append32(0)                                   // CRC (나중에 채움)
        local.append32(zip64 ? 0xFFFF_FFFF : 0)             // 압축 크기
        local.append32(zip64 ? 0xFFFF_FFFF : 0)             // 원래 크기
        local.append16(UInt16(nameBytes.count)); local.append16(UInt16(localExtra.count))
        local.append(nameBytes); local.append(localExtra)
        try out.write(contentsOf: local)

        var crc = CRC32()
        var compressedSize: UInt64 = 0
        if !item.isDirectory, item.size > 0 {
            let input = try FileHandle(forReadingFrom: item.source)
            defer { try? input.close() }
            if method == 0 {
                while let chunk = try input.read(upToCount: 1 << 20), !chunk.isEmpty {
                    crc.update(chunk)
                    try out.write(contentsOf: chunk)
                    compressedSize += UInt64(chunk.count)
                    guard onBytes(UInt64(chunk.count)) else { throw Failure.cancelled }
                }
            } else {
                compressedSize = try deflate(input, into: out, crc: &crc, onBytes: onBytes)
            }
        }
        let end = try out.offset()

        // 머리글의 CRC·크기를 채운다
        let crcOffset = offset + 14
        try out.seek(toOffset: crcOffset)
        var patch = Data()
        patch.append32(crc.value)
        if zip64 {
            try out.write(contentsOf: patch)
            try out.seek(toOffset: offset + 30 + UInt64(nameBytes.count) + 4)
            var sizes = Data(); sizes.append64(item.size); sizes.append64(compressedSize)
            try out.write(contentsOf: sizes)
        } else {
            patch.append32(UInt32(compressedSize)); patch.append32(UInt32(item.size))
            try out.write(contentsOf: patch)
        }
        try out.seek(toOffset: end)

        // 중앙 디렉터리 레코드
        let needsZip64Central = zip64 || offset >= 0xFFFF_FFFF
        var centralExtra = Data()
        if needsZip64Central {
            var body = Data()
            if zip64 { body.append64(item.size); body.append64(compressedSize) }
            if offset >= 0xFFFF_FFFF { body.append64(offset) }
            centralExtra.append16(0x0001); centralExtra.append16(UInt16(body.count)); centralExtra.append(body)
        }
        centralExtra.append(timestamp)
        if let unicodeExtra { centralExtra.append(unicodeExtra) }

        let unixMode = UInt32(item.isDirectory ? 0o040000 : 0o100000) | UInt32(item.permissions & 0o777)
        let dosAttributes: UInt32 = item.isDirectory ? 0x10 : 0x20

        var record = Data()
        record.append32(0x0201_4B50)
        record.append16(0x031E)                              // 만든 곳: Unix, 3.0
        record.append16(needsZip64Central ? 45 : versionNeeded)
        record.append16(flags); record.append16(method)
        record.append16(dosTime); record.append16(dosDate)
        record.append32(crc.value)
        record.append32(zip64 ? 0xFFFF_FFFF : UInt32(compressedSize))
        record.append32(zip64 ? 0xFFFF_FFFF : UInt32(item.size))
        record.append16(UInt16(nameBytes.count)); record.append16(UInt16(centralExtra.count)); record.append16(0)
        record.append16(0); record.append16(0)
        record.append32(unixMode << 16 | dosAttributes)
        record.append32(offset >= 0xFFFF_FFFF ? 0xFFFF_FFFF : UInt32(offset))
        record.append(nameBytes); record.append(centralExtra)
        return Written(centralRecord: record)
    }

    /// raw DEFLATE (Compression의 COMPRESSION_ZLIB은 머리글 없는 RFC 1951 스트림)
    private func deflate(_ input: FileHandle, into out: FileHandle, crc: inout CRC32,
                         onBytes: (UInt64) -> Bool) throws -> UInt64 {
        let bufferSize = 1 << 20
        let destination = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { destination.deallocate() }
        var stream = compression_stream(dst_ptr: destination, dst_size: bufferSize, src_ptr: destination, src_size: 0, state: nil)
        guard compression_stream_init(&stream, COMPRESSION_STREAM_ENCODE, COMPRESSION_ZLIB) == COMPRESSION_STATUS_OK else {
            throw Failure.compression
        }
        defer { compression_stream_destroy(&stream) }

        var written: UInt64 = 0
        var finished = false
        while !finished {
            let chunk = try input.read(upToCount: bufferSize) ?? Data()
            let isLast = chunk.isEmpty
            crc.update(chunk)
            try chunk.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
                stream.src_ptr = raw.bindMemory(to: UInt8.self).baseAddress ?? UnsafePointer(destination)
                stream.src_size = chunk.count
                repeat {
                    stream.dst_ptr = destination
                    stream.dst_size = bufferSize
                    let status = compression_stream_process(&stream, isLast ? Int32(COMPRESSION_STREAM_FINALIZE.rawValue) : 0)
                    guard status != COMPRESSION_STATUS_ERROR else { throw Failure.compression }
                    let produced = bufferSize - stream.dst_size
                    if produced > 0 {
                        try out.write(contentsOf: Data(bytes: destination, count: produced))
                        written += UInt64(produced)
                    }
                    if status == COMPRESSION_STATUS_END { finished = true }
                } while stream.src_size > 0 || (isLast && !finished)
            }
            if !chunk.isEmpty, !onBytes(UInt64(chunk.count)) { throw Failure.cancelled }
        }
        return written
    }

    /// MS-DOS 날짜·시각 (현지 시각, 1980–2107년)
    static func dosDateTime(_ date: Date) -> (time: UInt16, date: UInt16) {
        let c = Calendar(identifier: .gregorian).dateComponents(in: .current, from: date)
        let year = min(max((c.year ?? 1980) - 1980, 0), 127)
        let time = UInt16((c.hour ?? 0) << 11 | (c.minute ?? 0) << 5 | (c.second ?? 0) / 2)
        let day = UInt16(year << 9 | (c.month ?? 1) << 5 | (c.day ?? 1))
        return (time, day)
    }
}
