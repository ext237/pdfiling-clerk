import Foundation
import SQLite3

/// A failed SQLite call.
public struct SQLiteError: Error, Equatable, Sendable {
    /// The SQLite result code.
    public let code: Int32
    /// The SQLite error message.
    public let message: String

    /// Whether the file is damaged or is not a database, so that making it new loses nothing that reads.
    /// A busy or locked file is not damaged.
    public var meansDamaged: Bool {
        let primary = code & 0xff
        return primary == SQLITE_CORRUPT || primary == SQLITE_NOTADB
    }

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
    
    // Swift does not import the SQLITE_TRANSIENT macro
    private let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    /// Opens the database at `url`, and creates the file when it is missing.
    public init(url: URL) throws {
        var handle: OpaquePointer?
        let result = sqlite3_open_v2(url.path, &handle, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX, nil)
        
        if result != SQLITE_OK {
            let message = String(cString: sqlite3_errmsg(handle))
            sqlite3_close_v2(handle)
            throw SQLiteError(code: result, message: message)
        }
        
        self.handle = handle
        // Another connection may be writing: wait for it, and let readers read while it writes.
        sqlite3_busy_timeout(handle, 5000)
        try execute("PRAGMA foreign_keys = ON")
        try execute("PRAGMA journal_mode = WAL")
    }

    deinit {
        if let handle = self.handle {
            sqlite3_close_v2(handle)
        }
    }

    /// Returns an error for the given code.
    private func error(_ code: Int32) -> SQLiteError {
        let message = String(cString: sqlite3_errmsg(handle))
        return SQLiteError(code: code, message: message)
    }

    /// Runs one or more statements with no parameters.
    public func execute(_ sql: String) throws {
        lock.lock()
        defer { lock.unlock() }
        
        let result = sqlite3_exec(handle, sql, nil, nil, nil)
        if result != SQLITE_OK {
            throw error(result)
        }
    }

    /// Prepares a statement with the given values bound to its parameters.
    private func prepare(_ sql: String, _ values: [SQLiteValue]) throws -> OpaquePointer {
        var statement: OpaquePointer?
        let result = sqlite3_prepare_v2(handle, sql, -1, &statement, nil)
        
        guard result == SQLITE_OK, let statement else {
            sqlite3_finalize(statement)
            throw error(result == SQLITE_OK ? SQLITE_MISUSE : result)
        }
        
        let count = sqlite3_bind_parameter_count(statement)
        if values.count != count {
            sqlite3_finalize(statement)
            throw SQLiteError(code: SQLITE_RANGE, message: "The statement needs \(count) values.")
        }
        
        for (offset, value) in values.enumerated() {
            let index = offset + 1
            switch value {
            case .null:
                if sqlite3_bind_null(statement, Int32(index)) != SQLITE_OK {
                    sqlite3_finalize(statement)
                    throw error(SQLITE_ERROR)
                }
            case .integer(let int):
                if sqlite3_bind_int64(statement, Int32(index), int) != SQLITE_OK {
                    sqlite3_finalize(statement)
                    throw error(SQLITE_ERROR)
                }
            case .real(let double):
                if sqlite3_bind_double(statement, Int32(index), double) != SQLITE_OK {
                    sqlite3_finalize(statement)
                    throw error(SQLITE_ERROR)
                }
            case .text(let text):
                if sqlite3_bind_text(statement, Int32(index), text, -1, transient) != SQLITE_OK {
                    sqlite3_finalize(statement)
                    throw error(SQLITE_ERROR)
                }
            }
        }
        
        return statement
    }

    /// Runs one statement with `values` bound to its `?` parameters, in order.
    public func run(_ sql: String, _ values: [SQLiteValue] = []) throws {
        lock.lock()
        defer { lock.unlock() }
        
        let statement = try prepare(sql, values)
        defer { sqlite3_finalize(statement) }
        
        var result: Int32
        repeat {
            result = sqlite3_step(statement)
            if result != SQLITE_ROW && result != SQLITE_DONE {
                throw error(result)
            }
        } while result == SQLITE_ROW
    }

    /// Runs one statement with `values` bound to its `?` parameters, and returns each row as its column values.
    public func query(_ sql: String, _ values: [SQLiteValue] = []) throws -> [[SQLiteValue]] {
        lock.lock()
        defer { lock.unlock() }
        
        let statement = try prepare(sql, values)
        defer { sqlite3_finalize(statement) }
        
        var rows: [[SQLiteValue]] = []
        
        var result: Int32
        repeat {
            result = sqlite3_step(statement)
            if result == SQLITE_ROW {
                let columnCount = sqlite3_column_count(statement)
                var row: [SQLiteValue] = []
                for column in 0..<columnCount {
                    switch sqlite3_column_type(statement, column) {
                    case SQLITE_INTEGER:
                        row.append(.integer(sqlite3_column_int64(statement, column)))
                    case SQLITE_FLOAT:
                        row.append(.real(sqlite3_column_double(statement, column)))
                    case SQLITE_TEXT:
                        let text = sqlite3_column_text(statement, column).map { String(cString: $0) } ?? ""
                        row.append(.text(text))
                    default:
                        row.append(.null)
                    }
                }
                rows.append(row)
            } else if result != SQLITE_DONE {
                throw error(result)
            }
        } while result == SQLITE_ROW
        
        return rows
    }

    /// Runs `body` in one transaction. When `body` throws, the transaction rolls back and the error is thrown again.
    public func transaction(_ body: () throws -> Void) throws {
        lock.lock()
        defer { lock.unlock() }
        
        try execute("BEGIN IMMEDIATE")
        do {
            try body()
            try execute("COMMIT")
        } catch {
            try? execute("ROLLBACK")
            throw error
        }
    }
}
