# CLERK-004-T02-SUB3: One entry for each PDF

**Status:** Ready
**Parent:** [CLERK-004-T02](CLERK-004-T02-intake-scan-and-queue.md)
**Files:** `ClerkKit/Sources/ClerkEngine/IntakeScan.swift`
**Tests:** `pdfInTwoProfilesGoesToTheDeepestIngestFolder`

## Goal

Build `private static func deepestEntries(_ profiles: [ScanProfile]) -> [QueuedPDF]`. Change nothing else in the file.

## Current state

In `IntakeScan.swift`: `scan` calls `deepestEntries`, then `ready`. These work: `private static func key(_ url: URL) -> [String]` (at the top of `IntakeScan`), and `public static func files(of profile: ScanProfile, skipFolders: [URL]) -> [QueuedPDF]`. `deepestEntries` is a stub that returns `[]`.

## Changes

```swift
var best: [[String]: (entry: QueuedPDF, depth: Int)] = [:]
for profile in profiles {
    let ingestKey = key(profile.ingestFolder)
    let skipFolders = profiles.map(\.archiveRoot).filter { key($0) != ingestKey }
    let depth = profile.ingestFolder.pathComponents.count
    for entry in files(of: profile, skipFolders: skipFolders) {
        let pdfKey = key(entry.url)
        if let found = best[pdfKey], found.depth >= depth {
            continue
        }
        best[pdfKey] = (entry, depth)
    }
}
return best.values.map(\.entry)
```

Use this code as it is. If lint refuses the tuple, use a `private struct` with `entry` and `depth`.

## Done when

The test `pdfInTwoProfilesGoesToTheDeepestIngestFolder` passes, and no test that passed before fails.
