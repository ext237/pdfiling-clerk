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

/// A filing log of JSON lines. A run keeps the log of each profile in the App Group container,
/// at `logs/<profile id>.jsonl` (CLERK-004-R30). One open instance holds the writer lock.
/// `@unchecked Sendable`: the run of `ProcessingController` uses each log from one task at a time,
/// one PDF after the other, so no two calls overlap.
public final class FilingLog: @unchecked Sendable {
    /// The name of the log file of `init(ingestFolder:)`, used by tests and older logs.
    public static let fileName = "pdf-sort-log.jsonl"

    /// The log file of a profile in the container, `logs/<profile id>.jsonl` (CLERK-004-R30). It makes the folder.
    public static func containerLog(containerURL: URL, profileID: UUID) throws -> URL {
        let folder = containerURL.appendingPathComponent("logs", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent(profileID.uuidString + ".jsonl")
    }

    /// The URL of the log file.
    public let fileURL: URL

    /// The file descriptor, or -1 if closed.
    private var descriptor: Int32 = -1

    /// Whether we have checked the last byte of the file.
    private var checkedLastByte = false

    /// The time zone used for log records.
    private let timeZone: TimeZone

    /// Opens or creates the log `pdf-sort-log.jsonl` of `ingestFolder`, and takes the writer lock.
    public convenience init(ingestFolder: URL, timeZone: TimeZone = .current) throws {
        try self.init(fileURL: ingestFolder.appendingPathComponent(Self.fileName), timeZone: timeZone)
    }

    /// Opens or creates the log at `fileURL`, and takes the writer lock.
    public init(fileURL: URL, timeZone: TimeZone = .current) throws {
        self.fileURL = fileURL
        self.timeZone = timeZone

        var info = stat()
        let fileDescriptor = open(fileURL.path, O_RDWR | O_APPEND | O_CREAT | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK, 0o600)
        if fileDescriptor < 0 {
            throw FilingLogError.cannotOpen(errno: errno)
        }

        if fstat(fileDescriptor, &info) < 0 {
            let savedErrno = errno
            Darwin.close(fileDescriptor)
            throw FilingLogError.cannotOpen(errno: savedErrno)
        }

        if (info.st_mode & S_IFMT) != S_IFREG {
            Darwin.close(fileDescriptor)
            throw FilingLogError.cannotOpen(errno: EFTYPE)
        }

        let lockResult = flock(fileDescriptor, LOCK_EX | LOCK_NB)
        if lockResult < 0 {
            let savedErrno = errno
            Darwin.close(fileDescriptor)
            if savedErrno == EWOULDBLOCK {
                throw FilingLogError.logBusy
            } else {
                throw FilingLogError.cannotOpen(errno: savedErrno)
            }
        }

        descriptor = fileDescriptor
    }

    /// Writes `record` as one line, and flushes it to the disk before it returns.
    public func append(_ record: LogRecord) throws {
        if descriptor < 0 {
            throw FilingLogError.writeFailed(errno: EBADF)
        }

        var copy = record
        if let reason = copy.reason {
            copy.reason = String(LogRedaction.redact(reason).prefix(1000))
        }

        let encoder = makeJSONEncoder()
        guard let jsonData = try? encoder.encode(copy) else {
            throw FilingLogError.writeFailed(errno: EINVAL)
        }

        // Ensure we start on a new line if needed
        if !checkedLastByte {
            checkedLastByte = true
            var info = stat()
            if fstat(descriptor, &info) == 0 && info.st_size > 0 {
                var byte: Int8 = 0
                if pread(descriptor, &byte, 1, info.st_size - 1) == 1 && byte != 10 {
                    // File doesn't end with newline, so write one
                    try writeBytes([10])
                }
            }
        }

        // Write the JSON data plus newline
        var jsonBytes = [UInt8](jsonData)
        jsonBytes.append(10)  // Add newline at end
        try writeBytes(jsonBytes)

        // Flush to disk
        if fcntl(descriptor, F_FULLFSYNC) == -1 {
            // If full sync fails, fall back to fsync
            if fsync(descriptor) == -1 {
                throw FilingLogError.writeFailed(errno: errno)
            }
        }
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
        try read(fileURL: ingestFolder.appendingPathComponent(fileName))
    }

    /// Reads each valid record of the log at `fileURL`. A missing log gives no records.
    public static func read(fileURL: URL) throws -> LogReadResult {
        let fileDescriptor = open(fileURL.path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)

        if fileDescriptor < 0 {
            if errno == ENOENT {
                return LogReadResult(records: [], skippedLines: 0)
            }
            throw FilingLogError.cannotOpen(errno: errno)
        }

        var info = stat()
        if fstat(fileDescriptor, &info) < 0 {
            let savedErrno = errno
            Darwin.close(fileDescriptor)
            throw FilingLogError.cannotOpen(errno: savedErrno)
        }

        if (info.st_mode & S_IFMT) != S_IFREG {
            Darwin.close(fileDescriptor)
            throw FilingLogError.cannotOpen(errno: EFTYPE)
        }

        let size = Int(info.st_size)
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
            guard String(bytes: line, encoding: .utf8) != nil else {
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

    /// Creates a JSON encoder configured for log records.
    private func makeJSONEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let timeZone = timeZone
        encoder.dateEncodingStrategy = .custom { date, encoder in
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime]
            formatter.timeZone = timeZone
            var container = encoder.singleValueContainer()
            try container.encode(formatter.string(from: date))
        }
        return encoder
    }

    /// Writes bytes to the file descriptor, handling partial writes and interruptions.
    private func writeBytes(_ bytes: [UInt8]) throws {
        let count = bytes.count
        if count == 0 { return }

        try bytes.withUnsafeBufferPointer { buffer in
            guard let pointer = buffer.baseAddress else { return }
            var offset = 0
            while offset < count {
                let result = write(descriptor, pointer + offset, count - offset)
                if result < 0 {
                    if errno == EINTR { continue }
                    throw FilingLogError.writeFailed(errno: errno)
                }
                offset += result
            }
        }
    }
}
