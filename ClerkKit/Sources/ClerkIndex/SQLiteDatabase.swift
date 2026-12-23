import Foundation
import SQLite3

/// A failed SQLite call.
public struct SQLiteError: Error, Equatable, Sendable {
    /// The SQLite result code.
    public let code: Int32
    /// The SQLite error message.
    public let message: String

    /// Makes an error.
    public init(code: Int32, message: String) {
        self.code = code
        self.message = message
    }
}

/// A bound parameter, or the value of one column.
public enum SQLiteValue: Equatable, Sendable {
    case null
    case integer(Int64)
    case real(Double)
    case text(String)
}

/// One SQLite connection. Each public call holds `lock`, so threads can share it.
/// Each statement uses bound parameters. CLERK-ADR-002.
public final class SQLiteDatabase: @unchecked Sendable {
    private var handle: OpaquePointer?
    private let lock = NSRecursiveLock()

    /// Opens the database at `url`, and creates the file when it is missing.
    public init(url: URL) throws {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    deinit {
    }

    /// Runs one or more statements with no parameters.
    public func execute(_ sql: String) throws {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// Runs one statement with `values` bound to its `?` parameters, in order.
    public func run(_ sql: String, _ values: [SQLiteValue] = []) throws {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// Runs one statement with `values` bound to its `?` parameters, and returns each row as its column values.
    public func query(_ sql: String, _ values: [SQLiteValue] = []) throws -> [[SQLiteValue]] {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// Runs `body` in one transaction. When `body` throws, the transaction rolls back and the error is thrown again.
    public func transaction(_ body: () throws -> Void) throws {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }
}
