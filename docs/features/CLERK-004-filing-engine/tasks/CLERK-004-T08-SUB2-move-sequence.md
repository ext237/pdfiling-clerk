# CLERK-004-T08-SUB2: Move sequence

**Status:** Replaced by SUB3. The coder wrote one 111-line function, and a failed step logged no error record.
**Parent:** [CLERK-004-T08](CLERK-004-T08-staged-move.md)
**Files:** `ClerkKit/Sources/ClerkEngine/StagedMove.swift`
**Tests:** `movesAndLogsInOrder`, `takenNameGetsTheNextSuffix`, `failedStepKeepsTheSourceAndLogsError`, `unwritableLogStopsEachChange`

## Goal

`StagedMove.move(_:name:)` moves one PDF in the order of CLERK-004-R21 to R24, and handles each failure.

## Current state

- `StagedMove.swift` has `StagedMoveError`, `MovePlan`, and `StagedMove` with `log`, `init`, `stagedName(_:)` and a stub `move`. Keep the names, the signatures and the doc comments. Add `private` helpers, each at most 40 lines.
- Same module: `FileSteps.sha256(of:) -> String?`, `FileSteps.pageCount(of:) -> Int?`, `FileSteps.publish(_:in:name:) throws -> URL`, `FileSteps.syncToDisk(_:) throws`, and `FileStepError` (`code: Int32`). `FilingLog.append(_ record: LogRecord) throws` writes and flushes one record.
- `LogRecord` (module `ClerkModel`) has an init with `operationID`, `timestamp`, `recordType`, `sourcePath`, `sourceFingerprint`, and optional `stagedFingerprint`, `plannedDestination`, `finalDestination`, `outcome`, `reason`, `folderCreated`, `providerAndModel`.

## Changes

1. `private func write(_ record: LogRecord) throws`: `log.append(record)`; any error throws `StagedMoveError.logUnwritable`. Each record has `operationID: plan.operationID`, `timestamp: Date()`, `sourcePath: plan.source.path`, `sourceFingerprint: plan.sourceFingerprint`.
2. `move`, in order:
    1. `guard let first = name(1)` else throw `.fileStep(reason: "The PDF has no valid filename.")` with no record.
    2. Write the `intent` record, with `plannedDestination: plan.folder.appendingPathComponent(first).path`.
    3. When no item exists at `plan.folder`, create it with `FileManager.default.createDirectory(at:withIntermediateDirectories: false)`, and set `folderCreated = true`; else `folderCreated = false`.
    4. `let staged = plan.folder.appendingPathComponent(Self.stagedName(plan.operationID))`. `FileManager.default.copyItem(at: plan.source, to: staged)`.
    5. Verify `staged`: `FileSteps.sha256(of: staged) == plan.sourceFingerprint`, and `FileSteps.pageCount(of: staged)` is not nil and equals `FileSteps.pageCount(of: plan.source)`. Else fail with `"The staged copy did not verify."`.
    6. Write the `staged` record, with `stagedFingerprint: plan.sourceFingerprint`.
    7. `let published = try FileSteps.publish(staged, in: plan.folder, name: name)`.
    8. Verify `published` with `sha256`, else fail with `"The published copy did not verify."`. Then `FileSteps.syncToDisk(published)` and `FileSteps.syncToDisk(plan.folder)`.
    9. When `FileSteps.sha256(of: plan.source) != plan.sourceFingerprint`: write a `result` record with `finalDestination: published.path`, `outcome: .error`, `reason: "The source changed during the move. Both files were kept."`, and throw `.sourceChanged`.
    10. `FileManager.default.removeItem(at: plan.source)`.
    11. Write the `result` record with `finalDestination: published.path`, `outcome: plan.outcome`, `reason: plan.reason`, `folderCreated`, `providerAndModel: plan.providerAndModel`. Return `published`.
3. A failure in steps 3, 4, 5, 7, 8 or 10 ("fail with" a reason, or a thrown error): remove the staged copy when it exists (`try?`), keep the source, write a `result` record with `outcome: .error` and the reason, then throw. The reason of a thrown error is `"A file step failed."`. When the error is a `FileStepError` or an `NSError` whose `NSUnderlyingErrorKey` or own code is `ENOSPC`, use `"The disk is full."` and throw `.diskFull`; otherwise throw `.fileStep(reason:)`. A failure to write this record throws `.logUnwritable`.

## Done when

The four tests in `StagedMoveTests` pass, and no test that passed before fails.
