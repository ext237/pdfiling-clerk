import ClerkModel
import Foundation
import Darwin

extension FilingLog {
    /// Reads each valid record of the log of `ingestFolder`. A missing log gives no records.
    public static func read(ingestFolder: URL) throws -> LogReadResult {
        try read(fileURL: ingestFolder.appendingPathComponent(fileName))
    }

    /// Reads each valid record of the log at `fileURL`. A missing log gives no records.
    public static func read(fileURL: URL) throws -> LogReadResult {
        let fileDescriptor = try openReadDescriptor(at: fileURL)
        let size = try fileSize(of: fileDescriptor)
        if size == 0 {
            Darwin.close(fileDescriptor)
            return LogReadResult(records: [], skippedLines: 0)
        }

        let pointer = mmap(nil, size, PROT_READ, MAP_PRIVATE, fileDescriptor, 0)
        defer {
            if pointer != nil && pointer != UnsafeMutableRawPointer(bitPattern: -1) {
                munmap(pointer, size)
            }
            Darwin.close(fileDescriptor)
        }
        guard pointer != nil, pointer != UnsafeMutableRawPointer(bitPattern: -1) else {
            throw FilingLogError.cannotOpen(errno: errno)
        }
        return decodeLines(UnsafeRawBufferPointer(start: pointer, count: size))
    }

    /// Opens a log for read-only validation.
    private static func openReadDescriptor(at fileURL: URL) throws -> Int32 {
        let fileDescriptor = open(fileURL.path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)
        if fileDescriptor < 0 {
            if errno == ENOENT { return -1 }
            throw FilingLogError.cannotOpen(errno: errno)
        }
        var info = stat()
        guard fstat(fileDescriptor, &info) == 0 else {
            let savedErrno = errno
            Darwin.close(fileDescriptor)
            throw FilingLogError.cannotOpen(errno: savedErrno)
        }
        guard (info.st_mode & S_IFMT) == S_IFREG else {
            Darwin.close(fileDescriptor)
            throw FilingLogError.cannotOpen(errno: EFTYPE)
        }
        return fileDescriptor
    }

    /// Returns the size of an open log, handling a missing log.
    private static func fileSize(of descriptor: Int32) throws -> Int {
        if descriptor == -1 { return 0 }
        var info = stat()
        guard fstat(descriptor, &info) == 0 else {
            let savedErrno = errno
            Darwin.close(descriptor)
            throw FilingLogError.cannotOpen(errno: savedErrno)
        }
        return Int(info.st_size)
    }

    /// Decodes complete lines from a mapped log buffer.
    private static func decodeLines(_ buffer: UnsafeRawBufferPointer) -> LogReadResult {
        let lines = buffer.split(separator: 10, omittingEmptySubsequences: false).dropLast()
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var records: [LogRecord] = []
        var skippedLines = 0
        for line in lines {
            guard line.count <= 65_536,
                  String(bytes: line, encoding: .utf8) != nil,
                  let record = try? decoder.decode(LogRecord.self, from: Data(line)) else {
                skippedLines += 1
                continue
            }
            records.append(record)
        }
        return LogReadResult(records: records, skippedLines: skippedLines)
    }
}
