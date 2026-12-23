# CLERK-006-T02: Processing controller

**Status:** Ready
**Subtasks:** the first try failed (one 109-line function, 3 tests failed). The supervisor wrote `run`; [SUB1](CLERK-006-T02-SUB1-process-one.md) builds its two helpers.
**Feature:** [CLERK-006](../CLERK-006-FEATURE.md)
**Covers:** CLERK-006-R03, CLERK-006-R04, CLERK-006-R25, CLERK-006-R26, CLERK-006-R27, CLERK-004-R01, CLERK-004-R10, CLERK-003-R20
**Files:** `ClerkKit/Sources/ClerkEngine/ProcessingController.swift`
**Tests:** `runFilesEachPdfOldestFirstThenReleasesTheLock`, `noProfileOrAHeldLockDoesNotStart`, `modelFailureTurnsProcessingOffAndKeepsThePdf`, `pauseStopsAfterTheCurrentPdf`

## Goal

`ProcessingController.run(profiles:onEvent:)` takes the run lock, sets `state` to `on`, files one PDF at a time, oldest first, and stops when the queue is empty, after a pause, or at an error that turns processing off. Then it sets `state` to `off` and releases the lock.

## Current state

- `ProcessingController.swift` has `RunProfile`, `StopCause`, `RunEvent`, and the actor `ProcessingController` with `containerURL`, `holder`, `pipelineFor`, `pauseRequested`, and stubs `requestPause` and `run`. Keep the names, the signatures and the doc comments. Add `private` helpers, each at most 40 lines.
- These work: `RunLock(containerURL:)` with `acquire(holder:processID:now:) throws -> Bool` (throws `RunLockError.held(RunLockHolder?)`) and `release()`; `SharedState(containerURL:)` with `read()` and `write(_:)` (`state` is `.off`, `.on` or `.pausing`); `FilingLog(ingestFolder:) throws` and `close()`; `IntakeScan.scan(_ profiles: [ScanProfile], skipPaths: Set<String>, now: Date) -> [QueuedPDF]` (`profileID`, `url`); `pipeline.process(_ pdf: URL, profile: PipelineProfile) async throws -> PipelineResult` (`newCategory: String?`); `StagedMoveError` (`.logUnwritable`, `.diskFull`, `.fileStep(reason:)`, `.sourceChanged`); `OllamaError` (module `ClerkClassify`).

## Changes

1. `private func setState(_ state: ProcessingState)`: `let shared = SharedState(containerURL: containerURL)`; `var values = shared.read()`; set `values.state`; `try? shared.write(values)`.
2. `requestPause()`: `pauseRequested = true`; `setState(.pausing)`.
3. `run(profiles:onEvent:)`:
    1. `pauseRequested = false`. When `profiles` is empty, return `.noProfileEnabled`.
    2. `let lock = RunLock(containerURL: containerURL)`. Call `try lock.acquire(holder: holder)`. On `RunLockError.held(let found)` return `.lockHeld(found)`; on any other error return `.lockHeld(nil)`. Use `defer { lock.release() }` after it succeeds.
    3. `setState(.on)`. Use `defer { setState(.off) }`.
    4. Open one `FilingLog(ingestFolder: profile.scan.ingestFolder)` for each profile, keyed by `profile.scan.profileID`. When one throws, close the open ones and return `.logUnwritable(profileName: profile.name)`. Close all logs before `run` returns.
    5. `var profiles` is a mutable copy of the list, and `var skipped: Set<String> = []`.
    6. Loop:
        1. When `pauseRequested`, return `.paused`.
        2. `let queue = IntakeScan.scan(profiles.map(\.scan), skipPaths: skipped, now: Date())`. When it is empty, return `.finished`.
        3. Take `queue[0]` and its profile (by `profileID`). `onEvent(.processing(fileName: pdf.url.lastPathComponent, profileName: profile.name))`.
        4. `let result = try await pipelineFor(profile, log).process(pdf.url, profile: profile.pipeline)`. Then `onEvent(.moved(result, profileName: profile.name))`. When `result.newCategory` is a name: `onEvent(.newCategory(name, profileName: profile.name))`, and add `FilingCategory(id: UUID(), profileID: profile.scan.profileID, name: name, checked: true, removed: false, source: .model)` to the categories of that profile in `profiles`, so the next PDF sees it.
        5. Errors: `StagedMoveError.logUnwritable` returns `.logUnwritable(profileName: profile.name)`. `StagedMoveError.diskFull` returns `.diskFull`. `StagedMoveError.fileStep(let reason)` sends `.keptInPlace(fileName:reason:)` and adds `pdf.url.path` to `skipped`. `StagedMoveError.sourceChanged` does the same, with the reason `"The PDF changed during the move."`. Any `OllamaError` returns `.modelNotAvailable(modelName: profile.modelName)`. Any other error sends `.keptInPlace` with `"The PDF could not be processed."` and adds it to `skipped`.

`RunProfile`, `PipelineProfile` and `ScanProfile` have `let` fields: make a new `PipelineProfile` with the longer category list, and a new `RunProfile` with it.

## Done when

The four tests in `ProcessingControllerTests` pass, and no test that passed before fails.
