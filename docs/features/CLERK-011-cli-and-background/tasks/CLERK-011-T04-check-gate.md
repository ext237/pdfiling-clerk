# CLERK-011-T04: Scheduled check rules

**Status:** Ready
**Feature:** [CLERK-011](../CLERK-011-FEATURE.md)
**Covers:** CLERK-011-R09, CLERK-011-R10, CLERK-011-R11, CLERK-011-R12, CLERK-011-R24
**Files:** `ClerkKit/Sources/ClerkApp/Headless/ScheduledCheckGate.swift`
**Tests:** `ScheduledCheckGateTests`

## Goal

`ScheduledCheckGate` decides whether a scheduled check files, maps a stop cause to an exit code, and gives the line for a skipped check.

## Current state

- `ScheduledCheckGate.swift` has `CheckDecision` and `ScheduledCheckGate` with four functions that call `fatalError`. Keep the names, signatures and doc comments. Add `private static` helpers if needed, each at most 40 lines.
- `ProcessingState` (in `ClerkStorage`): `.off`, `.on`, `.pausing`.
- `RunLockHolder` (in `ClerkStorage`) has `holder: String`, `processID: Int32`, `startedAt: Date`.
- `StopCause` (in `ClerkEngine`): `.finished`, `.paused`, `.noProfileEnabled`, `.lockHeld(RunLockHolder?)`, `.logUnwritable(profileName: String)`, `.modelNotAvailable(modelName: String)`, `.diskFull`.
- `ClerkExitCode` (in `ClerkCommandLine.swift`, same module) has `success` 0, `wrongUsage` 1, `runLockHeld` 2, `modelNotAvailable` 3, `folderOrLogFailed` 4.

## Changes

1. `beforeProfiles`, in this order:
   - `appOpen` and `state` is `.off` or `.pausing`: `.appIsOff`.
   - `lockHolder` is not nil: `.locked(holder: lockHolder.holder)`.
   - Else nil.
2. `afterScan`: `watchedProfiles == 0` gives `.nothingWatched`; else `waitingPDFs == 0` gives `.idle`; else `.file`.
3. `exitCode(for:)`: `.finished`, `.paused`, `.noProfileEnabled` give `ClerkExitCode.success`. `.lockHeld` gives `runLockHeld`. `.modelNotAvailable` gives `modelNotAvailable`. `.logUnwritable` and `.diskFull` give `folderOrLogFailed`. Use a `switch` with no `default`.
4. `skipLine(_:)`:
   - `.appIsOff`: `Skipped: the app is open and processing is off.`
   - `.locked(holder: name)` with a name: `Skipped: <name> is filing.`; with nil: `Skipped: another run is filing.`
   - `.nothingWatched`: `Skipped: no profile watches its folder.`
   - `.idle`: `Skipped: no PDF waits.`
   - `.file`: nil.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `ScheduledCheckGateTests` pass, and no test that passed before fails.
