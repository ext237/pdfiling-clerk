# CLERK-004-T02-SUB4: Ready PDFs, oldest first

**Status:** Ready
**Parent:** [CLERK-004-T02](CLERK-004-T02-intake-scan-and-queue.md)
**Files:** `ClerkKit/Sources/ClerkEngine/IntakeScan.swift`
**Tests:** `queueIsOldestFirstAndSkipsArchivesAndWaitingFiles`, `pdfInTwoProfilesGoesToTheDeepestIngestFolder`

## Goal

Build `private static func ready(_ entries: [QueuedPDF], skipPaths: Set<String>, now: Date) -> [QueuedPDF]`. Change nothing else in the file.

## Current state

In `IntakeScan.swift`: `scan` calls `deepestEntries`, then `ready`. `deepestEntries` and `private static func key(_ url: URL) -> [String]` work. `ready` only sorts by `modified`.

## Changes

```swift
let skipped = Set(skipPaths.map { key(URL(fileURLWithPath: $0)) })
return entries
    .filter { now.timeIntervalSince($0.modified) >= settleSeconds }
    .filter { !skipped.contains(key($0.url)) }
    .sorted { left, right in
        left.modified == right.modified ? left.url.path < right.url.path : left.modified < right.modified
    }
```

Use this code as it is.

## Done when

The two tests pass, and no test that passed before fails.
