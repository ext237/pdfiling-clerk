# CLERK-004-T02-SUB1: Walk one profile

**Status:** Ready
**Parent:** [CLERK-004-T02](CLERK-004-T02-intake-scan-and-queue.md)
**Files:** `ClerkKit/Sources/ClerkEngine/IntakeScan.swift`
**Tests:** `walkFindsPdfsAndSkipsReservedAndHiddenFiles`, `sharedRootGivesOnlyLoosePdfs`, `linksAndAliasesAreNotFollowed`

## Goal

`IntakeScan.files(of:skipFolders:)` returns the PDFs of one profile. `scan` stays a stub (SUB2 builds it).

## Current state

`IntakeScan.swift` has `ScanProfile`, `QueuedPDF`, and `IntakeScan` with `reservedFolderNames`, `settleSeconds`, and stubs `files` and `scan`. Keep the names, the signatures and the doc comments. Add `private static` helpers.

## Changes

1. `private static func key(_ url: URL) -> [String]`: `url.resolvingSymlinksInPath().pathComponents` with each one lowercased. Two folders are the same when their keys are equal.
2. `let keys: [URL.ResourceKey] = [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey, .isAliasFileKey, .contentModificationDateKey]`.
3. `private static func entry(_ url: URL, profile: ScanProfile) -> QueuedPDF?`: read `url.resourceValues(forKeys: Set(keys))` (nil when it throws). Return nil unless `isRegularFile == true`, `isSymbolicLink != true`, `isAliasFile != true`, and `url.pathExtension.lowercased() == "pdf"`. Else return `QueuedPDF(profileID: profile.profileID, url: url, modified: values.contentModificationDate ?? .distantPast)`.
4. `files(of:skipFolders:)`:
    1. When `key(profile.ingestFolder) == key(profile.archiveRoot)`: list `FileManager.default.contentsOfDirectory(at: profile.ingestFolder, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles])` (empty when it throws), and return the non-nil `entry` of each one.
    2. Otherwise use `FileManager.default.enumerator(at: profile.ingestFolder, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles, .skipsPackageDescendants])`. For each `URL`:
        - When `isSymbolicLink == true`: skip it. (The enumerator does not enter a link.)
        - When `isDirectory == true`: when its name, lowercased, is one of `reservedFolderNames` lowercased, or `key(url)` equals `key` of one of `skipFolders`, call `enumerator.skipDescendants()`. Then go on.
        - Otherwise add `entry(url, profile:)` when it is not nil.

## Done when

The three SUB1 tests in `IntakeScanTests` pass, and no test that passed before fails.
