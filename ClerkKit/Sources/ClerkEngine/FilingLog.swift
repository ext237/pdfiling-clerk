import ClerkModel
import Foundation
import Darwin

/// A failure of the filing log.
public enum FilingLogError: Error, Equatable, Sendable {
    /// Another open `FilingLog` holds the lock of this log file (CLERK-004-R29).
    case logBusy
    /// The log file does not open, is a symbolic link, or is not a regular file. The value is the `errno`.
    case cannotOpen(errno: Int32)
    /// A write or a flush failed. The value is the `errno`.
    case writeFailed(errno: Int32)
}

/// The records that `FilingLog.read(ingestFolder:)` found.
public struct LogReadResult: Equatable, Sendable {
    /// Each valid record, in file order.
    public var records: [LogRecord]
    /// The number of complete lines that are not a valid record.
    public var skippedLines: Int

    /// Makes a read result.
    public init(records: [LogRecord], skippedLines: Int) {
        self.records = records
        self.skippedLines = skippedLines
    }
}

/// The filing log `pdf-sort-log.jsonl` of one ingest folder. One open instance holds the writer lock.
public final class FilingLog {
    /// The name of the log file in the ingest folder (CLERK-004-R30).
    public static let fileName = "pdf-sort-log.jsonl"

    /// The URL of the log file.
    public let fileURL: URL

    /// The file descriptor, or -1 if closed.
    private var descriptor: Int32 = -1
    
    /// The time zone used for log records.
    private let timeZone: TimeZone

    /// Opens or creates the log of `ingestFolder`, and takes the writer lock.
    public init(ingestFolder: URL, timeZone: TimeZone = .current) throws {
        fileURL = ingestFolder.appendingPathComponent(Self.fileName)
        self.timeZone = timeZone
        
        var info = stat()
        let fd = open(fileURL.path, O_RDWR | O_APPEND | O_CREAT | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK, 0o600)
        if fd < 0 {
            throw FilingLogError.cannotOpen(errno: errno)
        }
        
        if fstat(fd, &info) < 0 {
            let savedErrno = errno
            Darwin.close(fd)
            throw FilingLogError.cannotOpen(errno: savedErrno)
        }
        
        if (info.st_mode & S_IFMT) != S_IFREG {
            Darwin.close(fd)
            throw FilingLogError.cannotOpen(errno: EFTYPE)
        }
        
        let lockResult = flock(fd, LOCK_EX | LOCK_NB)
        if lockResult < 0 {
            let savedErrno = errno
            Darwin.close(fd)
            if savedErrno == EWOULDBLOCK {
                throw FilingLogError.logBusy
            } else {
                throw FilingLogError.cannotOpen(errno: savedErrno)
            }
        }
        
        descriptor = fd
    }

    /// Writes `record` as one line, and flushes it to the disk before it returns.
    public func append(_ record: LogRecord) throws {
        // Stub implementation - will be implemented in a later task
    }

    /// Releases the writer lock and closes the file. A second call does nothing.
    public func close() {
        if descriptor >= 0 {
            flock(descriptor, LOCK_UN)
            Darwin.close(descriptor)
            descriptor = -1
        }
    }
    
    /// Deinitializes the FilingLog by closing it.
    deinit {
        close()
    }

    /// Reads each valid record of the log of `ingestFolder`. A missing log gives no records.
    public static func read(ingestFolder: URL) throws -> LogReadResult {
        let fileURL = ingestFolder.appendingPathComponent(fileName)
        let fd = open(fileURL.path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)
        
        if fd < 0 {
            if errno == ENOENT {
                return LogReadResult(records: [], skippedLines: 0)
            }
            throw FilingLogError.cannotOpen(errno: errno)
        }
        
        var info = stat()
        if fstat(fd, &info) < 0 {
            let savedErrno = errno
            Darwin.close(fd)
            throw FilingLogError.cannotOpen(errno: savedErrno)
        }
        
        if (info.st_mode & S_IFMT) != S_IFREG {
            Darwin.close(fd)
            throw FilingLogError.cannotOpen(errno: EFTYPE)
        }
        
        let size = Int(info.st_size)
        if size == 0 {
            Darwin.close(fd)
            return LogReadResult(records: [], skippedLines: 0)
        }
        
        let pointer = mmap(nil, size, PROT_READ, MAP_PRIVATE, fd, 0)
        defer {
            if pointer != nil && pointer != UnsafeMutableRawPointer(bitPattern: -1) {
                munmap(pointer, size)
            }
            Darwin.close(fd)
        }
        
        if pointer == nil || pointer == UnsafeMutableRawPointer(bitPattern: -1) {
            throw FilingLogError.cannotOpen(errno: errno)
        }
        
        let buffer = UnsafeRawBufferPointer(start: pointer, count: size)
        let lines = buffer.split(separator: 10, omittingEmptySubsequences: false)
        
        // Drop the last piece as it's an incomplete line
        let completeLines = lines.dropLast()
        
        var records: [LogRecord] = []
        var skippedLines = 0
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        for line in completeLines {
            // Check if the line is too long
            if line.count > 65_536 {
                skippedLines += 1
                continue
            }
            
            // Convert to string and check if it's valid UTF-8
            guard let lineString = String(bytes: line, encoding: .utf8) else {
                skippedLines += 1
                continue
            }
            
            // Try to decode the JSON record
            if let record = try? decoder.decode(LogRecord.self, from: Data(line)) {
                records.append(record)
            } else {
                skippedLines += 1
            }
        }
        
        return LogReadResult(records: records, skippedLines: skippedLines)
    }
}
