import Foundation

/// zip의 중앙 디렉터리만 읽는다 (이름·암호화 여부·크기). 압축 풀기는 bsdtar가 한다.
public struct ZipDirectory: Sendable {
    public struct Entry: Sendable {
        /// 이름 바이트 그대로
        public var rawName: Data
        /// 일반 목적 플래그 11번(UTF-8)
        public var isUTF8: Bool
        /// Info-ZIP 유니코드 경로 확장 필드(0x7075)에 든 UTF-8 이름 (원래 이름의 CRC가 맞을 때만)
        public var unicodePath: String?
        public var isEncrypted: Bool
        public var method: UInt16
        public var compressedSize: UInt64
        public var uncompressedSize: UInt64

        public var isDirectory: Bool { rawName.last == UInt8(ascii: "/") }

        public func name(using encoding: ZipNameEncoding) -> String? {
            if let unicodePath { return unicodePath }
            if isUTF8 { return String(data: rawName, encoding: .utf8) }
            return encoding.decode(rawName)
        }
    }

    public enum Failure: Error, Equatable {
        case notZip
        case truncated
    }

    public var entries: [Entry]

    /// 이름 인코딩을 정하는 데 볼 이름 (UTF-8 표시도, 유니코드 경로도 없는 것)
    public var legacyNames: [Data] {
        entries.filter { !$0.isUTF8 && $0.unicodePath == nil }.map(\.rawName)
    }

    public var isEncrypted: Bool { entries.contains { $0.isEncrypted } }
    public var totalUncompressedSize: UInt64 { entries.reduce(0) { sum, entry in
        let (total, overflow) = sum.addingReportingOverflow(entry.uncompressedSize)
        return overflow ? .max : total
    } }

    public init(url: URL) throws {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let fileSize = try handle.seekToEnd()
        guard fileSize >= 22 else { throw Failure.notZip }

        // 끝에서 중앙 디렉터리 끝 레코드(EOCD)를 찾는다 (주석이 최대 65,535바이트)
        let tailLength = min(fileSize, 22 + 65_535)
        try handle.seek(toOffset: fileSize - tailLength)
        let tail = try handle.read(upToCount: Int(tailLength)) ?? Data()
        guard let eocd = Self.endRecordIndex(in: tail) else { throw Failure.notZip }
        var count = UInt64(tail.u16(eocd + 10))
        var cdSize = UInt64(tail.u32(eocd + 12))
        var cdOffset = UInt64(tail.u32(eocd + 16))

        // ZIP64
        if count == 0xFFFF || cdSize == 0xFFFF_FFFF || cdOffset == 0xFFFF_FFFF, eocd >= 20,
           tail.u32(eocd - 20) == 0x0706_4B50 {
            let zip64Offset = tail.u64(eocd - 20 + 8)
            guard zip64Offset <= fileSize, fileSize - zip64Offset >= 56 else { throw Failure.truncated }
            try handle.seek(toOffset: zip64Offset)
            let record = try handle.read(upToCount: 56) ?? Data()
            guard record.count >= 56, record.u32(0) == 0x0606_4B50 else { throw Failure.truncated }
            count = record.u64(32)
            cdSize = record.u64(40)
            cdOffset = record.u64(48)
        }
        guard cdSize <= fileSize, cdOffset <= fileSize - cdSize else { throw Failure.truncated }
        try handle.seek(toOffset: cdOffset)
        let cd = try handle.read(upToCount: Int(cdSize)) ?? Data()
        guard UInt64(cd.count) == cdSize else { throw Failure.truncated }

        var entries: [Entry] = []
        var p = 0
        for _ in 0..<count {
            guard p + 46 <= cd.count, cd.u32(p) == 0x0201_4B50 else { throw Failure.truncated }
            let flags = cd.u16(p + 8)
            let method = cd.u16(p + 10)
            var compressed = UInt64(cd.u32(p + 20))
            var uncompressed = UInt64(cd.u32(p + 24))
            let nameLength = Int(cd.u16(p + 28))
            let extraLength = Int(cd.u16(p + 30))
            let commentLength = Int(cd.u16(p + 32))
            guard p + 46 + nameLength + extraLength + commentLength <= cd.count else { throw Failure.truncated }
            let name = cd.subdata(in: (p + 46)..<(p + 46 + nameLength))
            let extra = cd.subdata(in: (p + 46 + nameLength)..<(p + 46 + nameLength + extraLength))

            var unicodePath: String?
            var e = 0
            while e + 4 <= extra.count {
                let id = extra.u16(e)
                let size = Int(extra.u16(e + 2))
                guard e + 4 + size <= extra.count else { break }
                let body = extra.subdata(in: (e + 4)..<(e + 4 + size))
                if id == 0x0001 {
                    var q = 0
                    if uncompressed == 0xFFFF_FFFF, q + 8 <= body.count { uncompressed = body.u64(q); q += 8 }
                    if compressed == 0xFFFF_FFFF, q + 8 <= body.count { compressed = body.u64(q); q += 8 }
                } else if id == 0x7075, body.count > 5, body[body.startIndex] == 1,
                          body.u32(1) == CRC32.checksum(name) {
                    unicodePath = String(data: body.subdata(in: 5..<body.count), encoding: .utf8)
                }
                e += 4 + size
            }
            entries.append(Entry(rawName: name, isUTF8: flags & 0x0800 != 0, unicodePath: unicodePath,
                                 isEncrypted: flags & 0x0001 != 0, method: method,
                                 compressedSize: compressed, uncompressedSize: uncompressed))
            p += 46 + nameLength + extraLength + commentLength
        }
        self.entries = entries
    }

    /// 뒤에서부터 찾은 EOCD 위치. 레코드(22바이트)가 다 들어 있는 것만 인정한다.
    private static func endRecordIndex(in data: Data) -> Int? {
        let bytes = [UInt8](data)
        var i = bytes.count - 22
        while i >= 0 {
            if bytes[i] == 0x50, bytes[i + 1] == 0x4B, bytes[i + 2] == 0x05, bytes[i + 3] == 0x06 {
                return i
            }
            i -= 1
        }
        return nil
    }
}

extension Data {
    func u16(_ offset: Int) -> UInt16 {
        let i = startIndex + offset
        return UInt16(self[i]) | UInt16(self[i + 1]) << 8
    }

    func u32(_ offset: Int) -> UInt32 {
        let i = startIndex + offset
        return UInt32(self[i]) | UInt32(self[i + 1]) << 8 | UInt32(self[i + 2]) << 16 | UInt32(self[i + 3]) << 24
    }

    func u64(_ offset: Int) -> UInt64 {
        UInt64(u32(offset)) | UInt64(u32(offset + 4)) << 32
    }

    mutating func append16(_ v: UInt16) { append(UInt8(v & 0xFF)); append(UInt8(v >> 8)) }
    mutating func append32(_ v: UInt32) { for s in stride(from: 0, to: 32, by: 8) { append(UInt8((v >> UInt32(s)) & 0xFF)) } }
    mutating func append64(_ v: UInt64) { for s in stride(from: 0, to: 64, by: 8) { append(UInt8((v >> UInt64(s)) & 0xFF)) } }
}
