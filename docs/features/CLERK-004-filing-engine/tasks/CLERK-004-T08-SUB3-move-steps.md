# CLERK-004-T08-SUB3: Move steps

**Status:** Ready
**Parent:** [CLERK-004-T08](CLERK-004-T08-staged-move.md)
**Files:** `ClerkKit/Sources/ClerkEngine/StagedMove.swift`
**Tests:** `movesAndLogsInOrder`, `takenNameGetsTheNextSuffix`, `failedStepKeepsTheSourceAndLogsError`, `unwritableLogStopsEachChange`

## Goal

Build the two private helpers `publishVerified(_:staged:name:folderCreated:)` and `finish(_:published:folderCreated:)`. Change nothing else in the file.

## Current state

`move(_:name:)` works: it writes the `intent` record, calls `publishVerified`, then `finish`, and handles each failure (it removes the staged copy, logs `error`, and throws). These private helpers work: `record(_ plan:type:plannedDestination:) -> LogRecord` (a record with the common fields; `LogRecord` fields are `var`), and `write(_ record:) throws` (throws `StagedMoveError.logUnwritable`). `StepFailure(reason:)` is a private error. `publishVerified` and `finish` are stubs.

Same module: `FileSteps.sha256(of:) -> String?`, `FileSteps.pageCount(of:) -> Int?`, `FileSteps.publish(_:in:name:) throws -> URL`, `FileSteps.syncToDisk(_:) throws`.

## Changes

1. `publishVerified`, in order. Do not catch errors: a thrown error goes out to `move` as it is.
    1. When no item exists at `plan.folder.path`: `try FileManager.default.createDirectory(at: plan.folder, withIntermediateDirectories: false)`, then `folderCreated = true`.
    2. `try FileManager.default.copyItem(at: plan.source, to: staged)`.
    3. When `FileSteps.sha256(of: staged) != plan.sourceFingerprint`, or `FileSteps.pageCount(of: staged)` is nil, or it is not equal to `FileSteps.pageCount(of: plan.source)`: `throw StepFailure(reason: "The staged copy did not verify.")`.
    4. `var stagedRecord = record(plan, type: .staged)`, set `stagedRecord.stagedFingerprint = plan.sourceFingerprint`, and `try write(stagedRecord)`.
    5. `let published = try FileSteps.publish(staged, in: plan.folder, name: name)`.
    6. When `FileSteps.sha256(of: published) != plan.sourceFingerprint`: `throw StepFailure(reason: "The published copy did not verify.")`.
    7. `try FileSteps.syncToDisk(published)` and `try FileSteps.syncToDisk(plan.folder)`. Return `published`.
2. `finish`, in order:
    1. When `FileSteps.sha256(of: plan.source) != plan.sourceFingerprint`: make `var changed = record(plan, type: .result)` with `finalDestination = published.path`, `outcome = .error`, `reason = "The source changed during the move. Both files were kept."`; `try write(changed)`; `throw StagedMoveError.sourceChanged`.
    2. `try FileManager.default.removeItem(at: plan.source)`.
    3. `var done = record(plan, type: .result)` with `finalDestination = published.path`, `outcome = plan.outcome`, `reason = plan.reason`, `folderCreated = folderCreated`, `providerAndModel = plan.providerAndModel`. `try write(done)`.

## Done when

The four tests in `StagedMoveTests` pass, and no test that passed before fails.
