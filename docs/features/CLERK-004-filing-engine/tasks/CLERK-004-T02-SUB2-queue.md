# CLERK-004-T02-SUB2: Queue

**Status:** Replaced by SUB3, SUB4. The spec named a helper `key` that SUB1 had nested in `files`; the coder searched for it until its call limit.
**Parent:** [CLERK-004-T02](CLERK-004-T02-intake-scan-and-queue.md)
**Files:** `ClerkKit/Sources/ClerkEngine/IntakeScan.swift`
**Tests:** `queueIsOldestFirstAndSkipsArchivesAndWaitingFiles`, `pdfInTwoProfilesGoesToTheDeepestIngestFolder`

## Goal

`IntakeScan.scan(_:skipPaths:now:)` gives the queue of all profiles.

## Current state

`IntakeScan.swift` has a working `files(of:skipFolders:)` and a private `key(_ url: URL) -> [String]` (lowercased components of the resolved path). `scan` is a stub. Change only `scan`, and add `private static` helpers.

## Changes

1. For each profile: `skipFolders` is the `archiveRoot` of each profile in `profiles` whose `key(archiveRoot)` is not equal to `key(` this profile's `ingestFolder)`. Collect `files(of: profile, skipFolders:)` of each profile.
2. One entry for each PDF: group the entries by `key(entry.url)`. In a group with more than one entry, keep the entry whose profile has the `ingestFolder` with the most `pathComponents`.
3. Drop an entry when `now.timeIntervalSince(entry.modified) < settleSeconds`.
4. Drop an entry when `key(entry.url)` equals `key(URL(fileURLWithPath: path))` of one path in `skipPaths`.
5. Sort by `modified`, oldest first. On equal times, sort by `url.path`.

## Done when

The two SUB2 tests in `IntakeScanTests` pass, and no test that passed before fails.
