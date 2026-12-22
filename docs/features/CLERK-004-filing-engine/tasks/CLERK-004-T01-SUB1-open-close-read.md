# CLERK-004-T01-SUB1: Open, lock, close, and read the filing log

**Status:** Done
**Parent:** [CLERK-004-T01](CLERK-004-T01-log-writer.md)
**Files:** `ClerkKit/Sources/ClerkEngine/FilingLog.swift`
**Tests:** `oneWriterAtATimeAndNoLinkFollowing`

## Goal

`FilingLog` opens or creates the log file `pdf-sort-log.jsonl` in an ingest folder and holds a writer lock, so only one instance writes at a time. `FilingLog.read` reads the valid records back. The log file is untrusted: never follow a symbolic link, never block on a FIFO, refuse anything that is not a regular file, and never stop on a bad line. `append` stays a stub in this subtask.

## Current state

- `FilingLog.swift` has `FilingLogError` (`logBusy`, `cannotOpen(errno:)`, `writeFailed(errno:)`), `LogReadResult`, and `final class FilingLog` with stub bodies. Keep each public name, access level, signature, and doc comment.
- `LogRecord` (module `ClerkModel`) is `Codable` and complete. Do not change it.
- The file imports `ClerkModel` and `Foundation`. Add `import Darwin`.

## Changes

1. Stored properties of `FilingLog`, both `private`: `var descriptor: Int32` (-1 after close) and `let timeZone: TimeZone`.
2. `init(ingestFolder:timeZone:)`:
    1. `fileURL = ingestFolder.appendingPathComponent(Self.fileName)`. Store `timeZone`.
    2. `let fd = open(fileURL.path, O_RDWR | O_APPEND | O_CREAT | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK, 0o600)`. When `fd < 0`, throw `FilingLogError.cannotOpen(errno: errno)`. A symbolic link gives `ELOOP`.
    3. `fstat(fd, &info)`. When it fails, or `(info.st_mode & S_IFMT) != S_IFREG`, call `Darwin.close(fd)` and throw `.cannotOpen(errno: EFTYPE)` (for a failed `fstat`, use its `errno`).
    4. `flock(fd, LOCK_EX | LOCK_NB)`. When it fails, save `errno`, call `Darwin.close(fd)`, then throw `.logBusy` when the saved value is `EWOULDBLOCK`, else `.cannotOpen(errno: saved)`.
    5. `descriptor = fd`.
3. `close()`: when `descriptor >= 0`: `flock(descriptor, LOCK_UN)`, `Darwin.close(descriptor)`, then `descriptor = -1`. A second call does nothing. Add `deinit { close() }`.
    - Inside the class, a plain `close(fd)` calls the method `close()`. Always write `Darwin.close(...)` for the system call.
4. `static func read(ingestFolder:)`:
    1. `open(path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)`. When it fails with `ENOENT`, return `LogReadResult(records: [], skippedLines: 0)`. Other failures throw `.cannotOpen(errno: errno)`. No lock.
    2. `fstat`. Not a regular file: close and throw `.cannotOpen(errno: EFTYPE)`. Size 0: close and return no records.
    3. `mmap(nil, size, PROT_READ, MAP_PRIVATE, fd, 0)`. Swift has no `MAP_FAILED`: the call failed when the result is `nil` or equals `UnsafeMutableRawPointer(bitPattern: -1)`. Then close and throw `.cannotOpen(errno: errno)`. Use `defer` to `munmap` and `Darwin.close` before `read` returns, on each path.
    4. Make `UnsafeRawBufferPointer(start: pointer, count: size)`. Split it on byte `10` (`\n`) with `omittingEmptySubsequences: false`. Drop the last piece: it is the bytes after the last `\n`, an incomplete line.
    5. For each complete line: when it has more than 65,536 bytes, or `String(bytes: line, encoding: .utf8)` is nil, or it does not decode, add 1 to `skippedLines`. Decode with one `JSONDecoder` whose `dateDecodingStrategy` is `.iso8601`: `try? decoder.decode(LogRecord.self, from: Data(line))`.
    6. Return the records in file order with the count.
5. `append(_:)` stays an empty stub. Delete the line `// Stub of CLERK-004-T01, added by the task author. The developer replaces each body.`
6. No `print`, no console output.

## Examples

- Two `FilingLog(ingestFolder: same)`: the second throws `.logBusy`. After `first.close()` (twice), a new one opens. A new log file has mode `0o600`.
- `pdf-sort-log.jsonl` is a symbolic link: `init` and `read` throw `.cannotOpen(errno: ELOOP)`; the link target does not change.
- `pdf-sort-log.jsonl` is a folder: `init` throws `.cannotOpen`.
- A folder with no log: `read` gives no records and 0 skipped lines.

## Done when

The test `oneWriterAtATimeAndNoLinkFollowing` passes, and no test that passed before fails.
