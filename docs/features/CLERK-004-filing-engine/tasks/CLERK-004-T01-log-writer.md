# CLERK-004-T01: Log writer

`FilingLog` writes each `LogRecord` as one flushed JSON line in `pdf-sort-log.jsonl`, with one writer at a time, and reads the valid records back.

**Status:** Ready
**Subtasks:** [SUB1](CLERK-004-T01-SUB1-open-close-read.md), SUB2 (append), SUB3 (redaction)
**Feature:** [CLERK-004-FEATURE.md](../CLERK-004-FEATURE.md)
**Type:** feature
**Covers:** CLERK-004-R21, CLERK-004-R24, CLERK-004-R28, CLERK-004-R29, CLERK-004-R30, CLERK-004-R31, CLERK-004-R32, CLERK-004-S04, CLERK-004-S05
**Automates:** CLERK-004-Q11 (step 1, and step 2 in one process), CLERK-004-Q12, CLERK-004-S04 (one record), CLERK-004-S05 (the read only)
**Depends on:** CLERK-001-T02
**Estimate:** 90 min
**Tier:** t3. The task covers the `[security]` requirements CLERK-004-R31 and CLERK-004-R32, and reads an untrusted file. It adds a file lock, but no permission check or secret, so it is not `t4`.
**Patterns:** None. The task has no screen.
**Invariants:** (1) Each record that `append` writes is one line that ends with `\n`, and starts after a `\n` or at the start of the file. (2) The output of `LogRedaction.redact` has no run of 6 or more digits, with single spaces or dashes between them, except a `YYYY-MM-DD` date. It has no money amount. (3) At most one open `FilingLog` holds the lock of one log file. (4) `FilingLog.read` returns for each file content, and never throws for bad lines.
**Ready check:** reviewer-t3, 2026-12-20. Design check: reviewer, 2026-12-20.

## Goal

The engine can write the intent, staged, and result records of each operation to the log of the ingest folder, and read the records back for recovery. A reason in the log never holds an account number or a money amount.

## Requirements

**CLERK-004-R21** When the engine is about to change a file, it must first write and flush an intent record with the source fingerprint.

**CLERK-004-R24** When the move is complete, the engine must write a result record with the same `operation_id` and the actual destination.

**CLERK-004-R28** If the last line of the log is incomplete, then the engine must ignore it, and start each new record on a new line.

**CLERK-004-R29** The engine must let only one process write a log at a time.

**CLERK-004-R30** The engine must keep the log `pdf-sort-log.jsonl` in the top ingest folder of each profile, as UTF-8 with one JSON record on each line.
**Why:** Spec section 19.1.

**CLERK-004-R31** [security] The log must not contain credentials, extracted text, account numbers, or balances.

**CLERK-004-R32** [security] When the engine logs a reason, it must first replace each run of 6 or more digits, and each money amount, with `[removed]`.

- A run can have spaces or dashes between the digits, such as `1234 5678 9012`.
- A money amount is a number with a currency sign or code, such as `$1,204.55` or `1204.55 USD`.
**Why:** The reason comes from a model, and can contain an account number or a balance (spec section 19.1). Dates have fewer than 6 digits in a run.

**CLERK-004-S04** (security case) Private data in the log. Results whose reasons contain account numbers, amounts in 3 currencies, and the PDF text. The log has no account number, amount, or PDF text.

**CLERK-004-S05** (security case) Crafted log file. A log with invalid JSON lines, a 10 MB line, and intent records that point to paths outside the profile. The app does not stop. This task does the read. CLERK-004-T10 does the recovery part, in milestone 2.

The feature **Data** section gives the 15 fields of `log_record`. `ClerkKit/Sources/ClerkModel/LogRecord.swift` has them.

## Current state

- `ClerkKit/Sources/ClerkModel/LogRecord.swift` (new, added by the task author): `LogRecordType`, `FilingOutcome`, and `LogRecord` with the 15 fields and their JSON keys. The types are complete. Do not change this file.
- `ClerkKit/Sources/ClerkEngine/FilingLog.swift` (new, stub): `FilingLogError`, `LogReadResult`, and `FilingLog`. Each body is a stub.
- `ClerkKit/Sources/ClerkEngine/LogRedaction.swift` (new, stub): `LogRedaction.redact(_:)` returns its input.
- `ClerkKit/Package.swift`: the task author added the `ClerkEngine` library and target, with the dependencies `ClerkModel`, `ClerkStorage`, and `ClerkText`, and the `ClerkEngineTests` target. [src: docs/project/architecture.md]
- `ClerkKit/Sources/ClerkStorage/SettingsStore.swift` (CLERK-001-T02): copy its style for `errno` errors and file descriptors.
- `ClerkKit/Tests/ClerkEngineTests/FilingLogTests.swift`: the acceptance tests of this task. They compile and fail against the stubs.

## Changes

- `ClerkKit/Sources/ClerkEngine/FilingLog.swift`: keep each public name, access level, and signature of the stub. Replace each stub body. [src: CLERK-004-T08]
- `FilingLog.init(ingestFolder:timeZone:)`: [src: CLERK-004-R29, CLERK-004-R30]
    1. `fileURL` is `ingestFolder` + `pdf-sort-log.jsonl`. [src: CLERK-004-R30]
    2. Open the file with `open(2)` and the flags `O_RDWR | O_APPEND | O_CREAT | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK`, mode `0o600`. `O_NONBLOCK` stops a FIFO with this name from blocking the open. When `open` fails, throw `.cannotOpen(errno:)` with its `errno`. A symbolic link gives `ELOOP`. [src: CLERK-004-S05, new]
    3. Call `fstat`. When the file is not a regular file, close it and throw `.cannotOpen(errno: EFTYPE)`. [src: CLERK-004-S05, new]
    4. Call `flock(fd, LOCK_EX | LOCK_NB)`. When it fails with `EWOULDBLOCK`, close the file and throw `.logBusy`. Other failures throw `.cannotOpen(errno:)`. This is the `flock` rule of CLERK-ADR-003. [src: CLERK-004-R29, CLERK-ADR-003]
    5. Keep `timeZone` for the timestamps. [src: CLERK-004 Data section]
- `FilingLog.append(_ record: LogRecord) throws`: [src: CLERK-004-R21, CLERK-004-R28, CLERK-004-R30, CLERK-004-R32]
    1. Copy the record, and set `reason` to `LogRedaction.redact(reason)` when it is not nil. Then keep only the first 1,000 characters of `reason`, counted as Swift `Character` values (`String.prefix(1000)`). A model reason is one sentence, and the cap keeps each line far below the 65,536-byte read limit. [src: CLERK-004-R32, CLERK-004 Data section]
    2. Encode the copy with `JSONEncoder`, with `outputFormatting = [.sortedKeys, .withoutEscapingSlashes]`. Encode `timestamp` as ISO 8601 with the time zone, with no fractional seconds, in `timeZone`: `2026-12-20T14:03:07Z` for UTC, and `2026-12-20T08:03:07-06:00` for 6 hours west of UTC, with a colon in the offset. `operation_id` is the uppercase `uuidString`. A nil field is not written. [src: CLERK-004 Data section, new]
    3. Before the first write of this instance, read the last byte of the file with `pread` on the same descriptor, at the offset of the file size from `fstat` minus 1. When the file is not empty and the last byte is not `\n`, write `\n` first. [src: CLERK-004-R28]
    4. Write the JSON bytes and `\n` in one `write(2)` call. Repeat the call for a short write. [src: CLERK-004-R30]
    5. Call `fcntl(fd, F_FULLFSYNC)`. When it fails, call `fsync(fd)`. `append` returns only after the flush. [src: CLERK-004-R21]
    6. A failed write or flush throws `.writeFailed(errno:)`. Calling `append` after `close()` throws `.writeFailed(errno: EBADF)`. [src: CLERK-004-R25]
- `FilingLog.close()`: release the `flock` lock and close the file. A second call does nothing. `deinit` calls `close()`. [src: CLERK-004-R29]
- `FilingLog.read(ingestFolder:) throws -> LogReadResult`: [src: CLERK-004-R28, CLERK-004-S05]
    1. Open `pdf-sort-log.jsonl` with `O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK`. When the file does not exist (`ENOENT`), return no records and 0 skipped lines. Other failures throw `.cannotOpen(errno:)`. The read takes no lock. [src: CLERK-004-S05]
    2. Call `fstat` on that descriptor. When the file is not a regular file, close it and throw `.cannotOpen(errno: EFTYPE)`. A size of 0 gives no records. [src: CLERK-004-S05]
    3. Map the file from the same descriptor with `mmap(2)`, `PROT_READ` and `MAP_PRIVATE`, so a large log is not copied into memory. Do not open the path again. A failed `mmap` throws `.cannotOpen(errno:)`. Unmap and close before `read` returns. [src: CLERK-004-S05, new]
    4. Split the bytes on `\n`. Ignore the bytes after the last `\n`: they are an incomplete last line. [src: CLERK-004-R28]
    5. For each complete line: when it has more than 65,536 bytes, is not UTF-8, or does not decode as a `LogRecord`, add 1 to `skippedLines` and go on. Decode `timestamp` as ISO 8601 with a time zone. [src: CLERK-004-S05, new]
    6. Return the records in file order. [src: CLERK-004-T10]
- `ClerkKit/Sources/ClerkEngine/LogRedaction.swift`, `LogRedaction.redact(_ text: String) -> String`: replace each match with `[removed]`. [src: CLERK-004-R32]
    - A digit run: 6 or more ASCII digits, with at most one space or one dash between two digits. The run starts and ends with a digit. Example: `1234 5678 9012`. [src: CLERK-004-R32]
    - A date: 4 digits, a dash, 2 digits, a dash, and 2 digits, with no digit or dash right before or after it. Only the form counts, not the calendar. Keep each date, and find the digit runs in the text between the dates. Example: `2026-12-20 1234` stays. [src: CLERK-004-R32]
    - A money amount: a currency sign `$`, `€`, `£`, or `¥`, an optional space, and a number. Or a number, a space, and a currency code. Or a currency code, a space, and a number. A currency code is a whole word: no letter or digit is right before or after it. A number has no letter or digit right before it. [src: CLERK-004-R32]
    - A number: digits, with optional `,` thousands groups, and an optional `.` with 1 or more digits. A `.` with no digit after it, such as at the end of a sentence, is not part of the number. Example: `$12.345` becomes `[removed]`. [src: CLERK-004-Q12]
    - A currency code is a code in `Locale.commonISOCurrencyCodes`, such as `USD`, `SEK`, or `BRL`, in uppercase. `PDF` is not a currency code. [src: CLERK-004-R32]
    - Replace money amounts first, then digit runs. [src: new]

## Data and examples

Input: an existing log with the bytes `{"operation_id":"broken`, with no `\n`. `FilingLog(ingestFolder:timeZone: UTC)` appends an intent record, then a result record with the same `operation_id`. The log is then:

```text
{"operation_id":"broken
{"operation_id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","planned_destination":"/Archive/Banks/a.pdf","record_type":"intent","source_fingerprint":"ab12","source_path":"/In/a.pdf","timestamp":"2026-12-20T14:03:07Z"}
{"final_destination":"/Archive/Banks/a.pdf","operation_id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","outcome":"filed","reason":"Closing date found.","record_type":"result","source_fingerprint":"ab12","source_path":"/In/a.pdf","timestamp":"2026-12-20T14:03:07Z"}
```

`FilingLog.read` then gives the 2 records, and `skippedLines` 1, for the first line.

`LogRedaction.redact("Statement for account 12345678 with balance $1,250.00.")` gives `Statement for account [removed] with balance [removed].`.

## Errors

- The log file does not open, is a symbolic link, or is not a regular file: `.cannotOpen(errno:)`, with the `errno` of the failed call, or `EFTYPE`. Nothing is written. [src: CLERK-004-S05]
- Another open `FilingLog` holds the lock: `.logBusy`. [src: CLERK-004-R29]
- A write or a flush fails: `.writeFailed(errno:)`. The caller stops each file change. CLERK-004-T09 does that. [src: CLERK-004-R25]
- A bad line in `read`: skipped and counted, never thrown. [src: CLERK-004-S05]
- The code writes no line to the console or to the system log. [src: CLERK-004-R31]

## Controls

**Access:** The writer lock is a `flock` lock on the log file. The system releases it when the process stops. Only an instance that holds the lock writes. [src: CLERK-004-R29, CLERK-ADR-003]
**Input:** The log file is untrusted, because it is in the ingest folder. `O_NOFOLLOW` refuses a symbolic link, with `ELOOP`. `O_NONBLOCK` stops a FIFO from blocking an open. `fstat` refuses a file that is not regular, in `init` and in `read`. `read` skips each line over 65,536 bytes, not UTF-8, or not a `LogRecord`. [src: CLERK-004-S05]
**Output:** Each record is one JSON line from `JSONEncoder`, which escapes each control character, so a field value cannot start a new line. [src: CLERK-004-R30]
**Data:** `LogRecord` has no field for extracted text or a credential. `append` redacts `reason` with `LogRedaction.redact` before it encodes the record. A new log file has the mode `0o600`. [src: CLERK-004-R31, CLERK-004-R32, CLERK-004-S04]
**Limits:** `read` decodes no line over 65,536 bytes. [src: CLERK-004-S05, new]

## Acceptance tests

**Test file:** `ClerkKit/Tests/ClerkEngineTests/FilingLogTests.swift`
**Run:** `swift test --package-path ClerkKit --filter FilingLogTests`

1. `appendWritesOneJsonLinePerRecord`
    - Kind: example
    - Automates: CLERK-004-Q11 step 1
    - Given: the log of **Data and examples**, with the incomplete first line.
    - When: `append` writes the intent record and the result record, with the UTC time zone.
    - Then: the file text is exactly the 3 lines of **Data and examples**, each with `\n` at the end.
    - Then: `read` gives `[intent, result]` and `skippedLines` 1.
2. `readerSkipsBadLinesAndNeverStops`
    - Kind: property
    - Automates: CLERK-004-S05, the read part
    - Given: a valid intent line, 4 lines that are not a record, and a line of 10 MB.
    - Given: then 200 lines of random bytes from a seeded generator, the valid line again, and an incomplete last line.
    - When: `read` runs.
    - Then: rule: each complete line that is not a record is skipped and counted. The records are `[intent, intent]`, and `skippedLines` is 205.
    - Then: `read` on a folder with no log gives no records and 0 skipped lines.
3. `oneWriterAtATimeAndNoLinkFollowing`
    - Kind: example
    - Automates: CLERK-004-Q11 step 2, in one process
    - Given: a folder, a folder whose `pdf-sort-log.jsonl` is a symbolic link to `target.txt`, and a folder whose `pdf-sort-log.jsonl` is a folder.
    - When: two `FilingLog` instances open the same folder. Then the first closes two times, and a third opens. Then each other folder opens.
    - Then: the second open throws `.logBusy`. The third open succeeds. The new log file has the mode `0o600`.
    - Then: the link gives `.cannotOpen(errno: ELOOP)` for `init` and for `read`, and `target.txt` still has `keep`. The folder gives `.cannotOpen`.
4. `reasonsLoseDigitRunsAndAmounts`
    - Kind: property
    - Automates: CLERK-004-Q12, CLERK-004-S04 for one record
    - Given: the reason of CLERK-004-Q12. Each digit run of 1 to 12 digits, with no separator, a space, or a dash. 11 amounts in 6 currencies. 4 texts with no amount and no long run.
    - When: `redact` runs on each text. Then `append` writes a result record with the reason `Acct 1234 5678 9012 owes $1,204.55.`.
    - Then: rule: each run of 6 or more digits becomes `[removed]`, and each shorter run stays. Each amount becomes `[removed]`. Dates, `12 PDF pages`, and `page 3 of 4` stay.
    - Then: the log line has `"reason":"Acct [removed] owes [removed]."`, and no `9012` or `1,204`.
    - Then: a reason of 5,000 characters reads back with 1,000 characters.

## Keep working

- Each test in `ClerkKit/Tests/ClerkModelTests/`, `ClerkKit/Tests/ClerkStorageTests/`, `ClerkKit/Tests/ClerkTextTests/`, and `ClerkKit/Tests/clerkTests/` that passed before this task: it passes, with no change to its file.
- `LogRecord`, `LogRecordType`, and `FilingOutcome` keep each name and JSON key.

## Not in this task

- The order of intent, staged copy, `staged` record, publish, source removal, and result record. Done in CLERK-004-T08.
- Stopping each file change when the log cannot be written. Done in CLERK-004-T09.
- Recovery from the records of an interrupted operation. Done in CLERK-004-T10, in milestone 2.
- The run lock between the app and the command-line tool. Done in CLERK-011-T02.

## Questions

None.

## Work log

| Date | What was tried | Result | Next step |
| --- | --- | --- | --- |
| 2026-12-20 | Ready check reader (t3): 6 questions about the open flags, the read, FIFO files, the character unit, dates, and match edges. | Each answer is now a fact in **Changes** or **Controls**. Some ISO codes are also English words, such as `ALL`. A code next to a number then gives `[removed]`, which removes more text than needed. That is accepted. | None. |
