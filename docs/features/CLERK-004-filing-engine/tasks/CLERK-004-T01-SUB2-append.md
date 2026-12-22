# CLERK-004-T01-SUB2: Append one flushed JSON line per record

**Status:** Done
**Parent:** [CLERK-004-T01](CLERK-004-T01-log-writer.md)
**Files:** `ClerkKit/Sources/ClerkEngine/FilingLog.swift`
**Tests:** `appendWritesOneJsonLinePerRecord`, `readerSkipsBadLinesAndNeverStops`

## Goal

`FilingLog.append(_:)` writes a `LogRecord` as one JSON line that ends with `\n`, and flushes it to the disk before it returns. A record always starts on a new line, also when the file ends with an incomplete line.

## Current state

- `FilingLog.swift`: `init`, `close()`, `deinit`, and `read(ingestFolder:)` work. The class has `private var descriptor: Int32` (-1 after close) and `private let timeZone: TimeZone`. `append(_:)` is an empty stub. Keep everything else as it is.
- `LogRedaction.redact(_:)` (same module) returns its input for now. Call it anyway.
- `LogRecord` (module `ClerkModel`) is `Codable`, with `reason: String?` and `timestamp: Date`.

## Changes

1. Add `private var checkedLastByte = false` to `FilingLog`.
2. `append(_ record: LogRecord) throws`:
    1. When `descriptor < 0`, throw `FilingLogError.writeFailed(errno: EBADF)`.
    2. `var copy = record`. When `copy.reason` is not nil: `copy.reason = String(LogRedaction.redact(reason).prefix(1000))`.
    3. Encode `copy` with a `JSONEncoder`: `outputFormatting = [.sortedKeys, .withoutEscapingSlashes]`, and `dateEncodingStrategy = .custom` that encodes the date as a single string value from an `ISO8601DateFormatter` with `formatOptions = [.withInternetDateTime]` and `timeZone = self.timeZone`. UTC gives `2026-12-20T14:03:07Z`; 6 hours west gives `2026-12-20T08:03:07-06:00`. An encoding error throws `.writeFailed(errno: EINVAL)`.
    4. When `checkedLastByte` is false: set it to true, `fstat(descriptor, &info)`, and when `info.st_size > 0`, read 1 byte with `pread(descriptor, &byte, 1, info.st_size - 1)`. When that byte is not `10`, write a single `\n` first (with the write loop below).
    5. Write the JSON bytes plus `\n` as one buffer. Write loop: call `write(descriptor, pointer + offset, count - offset)` until all bytes are written. A result `< 0` throws `.writeFailed(errno: errno)`; retry when `errno == EINTR`.
    6. Flush: `fcntl(descriptor, F_FULLFSYNC)`. When it returns `-1`, call `fsync(descriptor)`; when that also returns `-1`, throw `.writeFailed(errno: errno)`.
3. Keep the doc comment of `append`. Put the encoder setup and the write loop in `private` helpers, so no function body has more than 60 lines.

## Example

An existing log holds `{"operation_id":"broken` with no `\n`. `append(intent)` then `append(result)` with UTC give:

```text
{"operation_id":"broken
{"operation_id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","planned_destination":"/Archive/Banks/a.pdf","record_type":"intent","source_fingerprint":"ab12","source_path":"/In/a.pdf","timestamp":"2026-12-20T14:03:07Z"}
{"final_destination":"/Archive/Banks/a.pdf","operation_id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","outcome":"filed","reason":"Closing date found.","record_type":"result","source_fingerprint":"ab12","source_path":"/In/a.pdf","timestamp":"2026-12-20T14:03:07Z"}
```

## Done when

The tests `appendWritesOneJsonLinePerRecord` and `readerSkipsBadLinesAndNeverStops` pass, and no test that passed before fails.
