import Compression
import Foundation

/// Compression 프레임워크로 파일 하나를 통째로 풀거나 만든다 (xz 등)
public enum StreamCodec {
    public enum Failure: Error { case failed }

    public static func process(_ input: URL, to output: URL, algorithm: compression_algorithm, encode: Bool) throws {
        guard FileManager.default.createFile(atPath: output.path, contents: nil) else { throw Failure.failed }
        let source = try FileHandle(forReadingFrom: input)
        let destination = try FileHandle(forWritingTo: output)
        defer {
            try? source.close()
            try? destination.close()
        }
        let size = 1 << 20
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: size)
        defer { buffer.deallocate() }
        let operation = encode ? COMPRESSION_STREAM_ENCODE : COMPRESSION_STREAM_DECODE
        var stream = compression_stream(dst_ptr: buffer, dst_size: size, src_ptr: buffer, src_size: 0, state: nil)
        guard compression_stream_init(&stream, operation, algorithm) == COMPRESSION_STATUS_OK else { throw Failure.failed }
        var isOpen = true
        defer { if isOpen { compression_stream_destroy(&stream) } }

        /// 한 번 처리해 나온 만큼 쓴다. 더 나아가지 못하면 손상된 파일로 본다 (제자리를 돌지 않게).
        func step(_ flags: Int32) throws -> compression_status {
            stream.dst_ptr = buffer
            stream.dst_size = size
            let before = stream.src_size
            let status = compression_stream_process(&stream, flags)
            guard status != COMPRESSION_STATUS_ERROR else { throw Failure.failed }
            let produced = size - stream.dst_size
            if produced > 0 { try destination.write(contentsOf: Data(bytes: buffer, count: produced)) }
            if status != COMPRESSION_STATUS_END, produced == 0, stream.src_size == before { throw Failure.failed }
            return status
        }

        // xz는 압축 데이터(스트림) 여러 개를 이어 붙이거나 사이·끝에 0을 채울 수 있다
        while let chunk = try source.read(upToCount: size), !chunk.isEmpty {
            try chunk.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
                stream.src_ptr = raw.bindMemory(to: UInt8.self).baseAddress!
                stream.src_size = chunk.count
                while stream.src_size > 0 {
                    if !isOpen {
                        if stream.src_ptr.pointee == 0 {
                            stream.src_ptr += 1
                            stream.src_size -= 1
                            continue
                        }
                        let (next, left) = (stream.src_ptr, stream.src_size)
                        guard compression_stream_init(&stream, operation, algorithm) == COMPRESSION_STATUS_OK else { throw Failure.failed }
                        isOpen = true
                        (stream.src_ptr, stream.src_size) = (next, left)
                    }
                    if try step(0) == COMPRESSION_STATUS_END {
                        compression_stream_destroy(&stream)
                        isOpen = false
                    }
                }
            }
        }
        // 입력이 끝났는데 스트림이 끝나지 않으면 잘린 파일이라 step이 오류를 낸다
        stream.src_ptr = UnsafePointer(buffer)
        stream.src_size = 0
        while isOpen {
            if try step(Int32(COMPRESSION_STREAM_FINALIZE.rawValue)) == COMPRESSION_STATUS_END {
                compression_stream_destroy(&stream)
                isOpen = false
            }
        }
    }
}
