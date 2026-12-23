# CLERK-005-T01: SQLite wrapper

**Status:** Ready
**Feature:** [CLERK-005](../CLERK-005-FEATURE.md)
**Covers:** CLERK-005-R01
**Files:** `ClerkKit/Sources/ClerkIndex/SQLiteDatabase.swift`
**Tests:** `SQLiteDatabaseTests`

## Goal

`SQLiteDatabase` runs SQL statements with bound parameters on one SQLite connection.

## Current state

- `SQLiteDatabase.swift` has `SQLiteError`, `SQLiteValue`, and the class with stub methods that throw. Keep the names, the signatures, and the doc comments. Add `private` helpers, each at most 40 lines.
- `import SQLite3` gives the C API. Swift does not import the `SQLITE_TRANSIENT` macro. Use `let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)`.

## Changes

1. `init(url:)`: `sqlite3_open_v2(url.path, &handle, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX, nil)`. When the result is not `SQLITE_OK`, read the message with `sqlite3_errmsg`, call `sqlite3_close_v2(handle)`, and throw `SQLiteError(code: result, message: message)`. Then run `execute("PRAGMA foreign_keys = ON")`.
2. `deinit`: `sqlite3_close_v2(handle)`.
3. A private `error(_ code: Int32) -> SQLiteError` that reads `String(cString: sqlite3_errmsg(handle))`.
4. `execute`: under `lock`, `sqlite3_exec(handle, sql, nil, nil, nil)`. Throw `error(result)` when it is not `SQLITE_OK`.
5. A private `prepare(_ sql: String, _ values: [SQLiteValue]) throws -> OpaquePointer`: `sqlite3_prepare_v2(handle, sql, -1, &statement, nil)`; throw on failure. When `values.count != sqlite3_bind_parameter_count(statement)`, finalize and throw `SQLiteError(code: SQLITE_RANGE, message: "The statement needs \(count) values.")`. Bind each value at index `i + 1`: `.null` with `sqlite3_bind_null`, `.integer` with `sqlite3_bind_int64`, `.real` with `sqlite3_bind_double`, `.text` with `sqlite3_bind_text(statement, index, text, -1, transient)`. Finalize and throw when a bind fails.
6. `run`: under `lock`, prepare, then `sqlite3_step` until it returns `SQLITE_DONE`. A result other than `SQLITE_ROW` or `SQLITE_DONE` throws `error(result)`. Always `sqlite3_finalize` (use `defer`).
7. `query`: under `lock`, prepare, then step. For each `SQLITE_ROW`, read each column `0..<sqlite3_column_count(statement)` by `sqlite3_column_type`: `SQLITE_INTEGER` gives `.integer(sqlite3_column_int64)`, `SQLITE_FLOAT` gives `.real(sqlite3_column_double)`, `SQLITE_TEXT` gives `.text(String(cString: sqlite3_column_text(statement, i)))`, else `.null`. Stop at `SQLITE_DONE`; any other result throws. Always finalize.
8. `transaction`: under `lock`, `execute("BEGIN IMMEDIATE")`, run `body()`, then `execute("COMMIT")`. When `body` throws, `try? execute("ROLLBACK")` and throw the error again. `lock` is an `NSRecursiveLock`, so `body` can call the other methods.

Use `lock.lock()` and `defer { lock.unlock() }` in each public method.

## Done when

The tests in `SQLiteDatabaseTests` pass, and no test that passed before fails.
