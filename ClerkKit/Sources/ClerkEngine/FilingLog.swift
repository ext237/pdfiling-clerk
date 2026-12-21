import ClerkModel
import Foundation

// Stub of CLERK-004-T01, added by the task author. The developer replaces each body.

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

    /// Opens or creates the log of `ingestFolder`, and takes the writer lock.
    public init(ingestFolder: URL, timeZone: TimeZone = .current) throws {
        fileURL = ingestFolder.appendingPathComponent(Self.fileName)
        throw FilingLogError.cannotOpen(errno: 0)
    }

    /// Writes `record` as one line, and flushes it to the disk before it returns.
    public func append(_ record: LogRecord) throws {}

    /// Releases the writer lock and closes the file. A second call does nothing.
    public func close() {}

    /// Reads each valid record of the log of `ingestFolder`. A missing log gives no records.
    public static func read(ingestFolder: URL) throws -> LogReadResult {
        LogReadResult(records: [], skippedLines: 0)
    }
}
