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
        var stream = compression_stream(dst_ptr: buffer, dst_size: size, src_ptr: buffer, src_size: 0, state: nil)
        guard compression_stream_init(&stream, encode ? COMPRESSION_STREAM_ENCODE : COMPRESSION_STREAM_DECODE, algorithm)
                == COMPRESSION_STATUS_OK else { throw Failure.failed }
        defer { compression_stream_destroy(&stream) }
        var finished = false
        while !finished {
            let chunk = try source.read(upToCount: size) ?? Data()
            let isLast = chunk.isEmpty
            try chunk.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
                stream.src_ptr = raw.bindMemory(to: UInt8.self).baseAddress ?? UnsafePointer(buffer)
                stream.src_size = chunk.count
                repeat {
                    stream.dst_ptr = buffer
                    stream.dst_size = size
                    let status = compression_stream_process(&stream, isLast ? Int32(COMPRESSION_STREAM_FINALIZE.rawValue) : 0)
                    guard status != COMPRESSION_STATUS_ERROR else { throw Failure.failed }
                    let produced = size - stream.dst_size
                    if produced > 0 { try destination.write(contentsOf: Data(bytes: buffer, count: produced)) }
                    if status == COMPRESSION_STATUS_END { finished = true }
                } while stream.src_size > 0 || (isLast && !finished && stream.dst_size == 0)
                if isLast, !finished {
                    // 입력이 끝났는데 스트림이 끝나지 않았다 = 잘린 파일
                    throw Failure.failed
                }
            }
        }
    }
}
