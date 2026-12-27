# CLERK-015-T15: Kept files in the Filing Log

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R09
**Files:** `ClerkKit/Sources/ClerkEngine/HistoryEntry+Move.swift`, `ClerkKit/Sources/ClerkEngine/ProcessingController+Processing.swift`
**Tests:** `KeptInPlaceHistoryTests`, `ProcessingControllerHistoryTests`, `ProcessingControllerTests`

## Goal

A file that a run leaves in the ingest folder, such as a file that cannot be turned into a PDF, gets a line in the Filing Log window (the history) with the reason and the outcome `error`.

## Current state

`HistoryEntry.kept(_:reason:profile:now:)` in `HistoryEntry+Move.swift` is a stub. `HistoryEntry.moved` in the same file shows how an entry is made. In `ProcessingController+Processing.swift`, `processOne` has three `catch` blocks that each do `onEvent(.keptInPlace(fileName: pdf.lastPathComponent, reason: ...)); skipped.insert(pdf.path); return nil`.

## Changes

1. Write the body of `kept` and remove the stub comment. The entry has:
   - `time`: `now.timeIntervalSince1970`; `profileID`: `profile.scan.profileID`; `profileName`: `profile.name`;
   - `oldName`: `file.lastPathComponent`; `newLocation`: `location(of: file, profile: profile.pipeline)`; `path`: `file.path`;
   - `outcome`: `.error`; `reason`: `String(LogRedaction.redact(reason).prefix(1000))`, as in `moved`; `filedBy`: `""`.
2. In `ProcessingController+Processing.swift`, add a private method next to `processOne`:
   `private func keep(_ pdf: URL, reason: String, profile: RunProfile, skipped: inout Set<String>, onEvent: @Sendable (RunEvent) -> Void)`
   with a doc comment. It calls `onEvent(.keptInPlace(fileName: pdf.lastPathComponent, reason: reason))`, then `_ = try? history?.add(HistoryEntry.kept(pdf, reason: reason, profile: profile, now: Date()))`, then `skipped.insert(pdf.path)`.
3. In each of the three `catch` blocks of `processOne`, call `keep(pdf, reason: ..., profile: profile, skipped: &skipped, onEvent: onEvent)` with the same reason as now, then `return nil`. Keep the other `catch` blocks as they are.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `KeptInPlaceHistoryTests`, `ProcessingControllerHistoryTests` and `ProcessingControllerTests` tests pass, and no test that passed before fails.
