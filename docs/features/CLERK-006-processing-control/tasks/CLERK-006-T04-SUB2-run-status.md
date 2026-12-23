# CLERK-006-T04-SUB2: Run status

**Status:** Ready
**Parent:** [CLERK-006-T04](CLERK-006-T04-main-window.md)
**Files:** `ClerkKit/Sources/ClerkApp/RunStatus.swift`
**Tests:** `eventsUpdateTheCurrentFileAndTheCounts`, `newCategoriesAreListedOnce`, `startClearsTheLastRunAndItsBanner`, `stopClearsTheCurrentFileAndSetsTheBanner`, `eachCauseHasItsBannerText`

## Goal

`RunStatus` keeps what the main window shows about the current run, from the run events and the stop cause.

## Current state

- `RunStatus.swift` has `AttentionFile` and `RunStatus` with stub methods. Keep the names, the properties, the signatures and the doc comments.
- `RunEvent` cases: `.processing(fileName:profileName:)`, `.moved(PipelineResult, profileName:)`, `.keptInPlace(fileName:reason:)`, `.newCategory(String, profileName:)`. `PipelineResult` has `destination: URL` and `decision` (`outcome: FilingOutcome`, `reason: String`).
- `StopCause` cases: `finished`, `paused`, `noProfileEnabled`, `lockHeld(RunLockHolder?)`, `logUnwritable(profileName:)`, `modelNotAvailable(modelName:)`, `diskFull`.

## Changes

1. `start(waiting:)`: set every property back to its initial value (`self = RunStatus()`), then `self.waiting = waiting`.
2. `apply(_:)`:
    - `.processing(let fileName, let profileName)`: set `currentFile` and `currentProfile`.
    - `.moved(let result, _)`: `processed += 1`; `waiting = max(0, waiting - 1)`. When `result.decision.outcome == .filed`, `filed += 1`. Else `needAttention += 1` and append `AttentionFile(fileName: result.destination.lastPathComponent, reason: result.decision.reason)`.
    - `.keptInPlace(let fileName, let reason)`: `processed += 1`; `waiting = max(0, waiting - 1)`; `needAttention += 1`; append `AttentionFile(fileName: fileName, reason: reason)`.
    - `.newCategory(let name, _)`: append `name` to `newFolders` when it is not there yet.
3. `stop(_:)`: `currentFile = nil`, `currentProfile = nil`, `banner = Self.bannerText(for: cause)`.
4. `bannerText(for:)`, exactly:
    - `.finished`, `.paused`: nil.
    - `.noProfileEnabled`: "No profile is enabled. Turn on a profile in Settings."
    - `.lockHeld`: "A command-line run or a scheduled check is filing. Start continues when it ends."
    - `.logUnwritable(let name)`: "The log cannot be written in the ingest folder of \(name). Check the folder permissions, then turn Start on."
    - `.modelNotAvailable(let model)`: "\(model) is not available. Check that it runs, then turn Start on."
    - `.diskFull`: "The disk is full. Free some space, then turn Start on."

## Done when

The 5 tests in `RunStatusTests` pass, and no test that passed before fails.
