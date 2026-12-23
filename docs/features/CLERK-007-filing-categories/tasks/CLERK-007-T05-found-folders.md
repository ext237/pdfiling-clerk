# CLERK-007-T05: Found folders

**Status:** Done
**Feature:** [CLERK-007](../CLERK-007-FEATURE.md)
**Covers:** CLERK-007-R19, CLERK-007-R20, CLERK-007-R26
**Files:** `ClerkKit/Sources/ClerkEngine/CategoryScan.swift`
**Tests:** `newFoldersBecomeCheckedFoundCategories`, `aScanKeepsTheStateOfEachCategory`, `unsafeReservedHiddenAndLinkedFoldersAreNotAdded`, `aMissingArchiveRootChangesNothing`

## Goal

`CategoryScan.scan(archiveRoot:categories:profileID:makeID:)` adds each new top-level folder of the archive root as a checked category, keeps the state of each category that exists, and lists the folders it may not add.

## Current state

- `CategoryScan.swift` has `CategoryScanResult` and a stub `scan`. Keep the names, the signatures and the doc comments. Add `private` helpers, each at most 40 lines.
- These work: `CategoryName.problem(_:) -> CategoryNameProblem?` (cases `empty`, `tooLong`, `unsafe`, `privateData`, `reserved`); `FilingCategory(id:profileID:name:checked:removed:source:)`; `CategorySource.found`.

## Changes

`scan`, in order:

1. `let entries = (try? FileManager.default.contentsOfDirectory(at: archiveRoot, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey], options: [.skipsHiddenFiles])) ?? []`.
2. Keep each entry whose `resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])` gives `isDirectory == true` and `isSymbolicLink != true`. Take `lastPathComponent` of each, and sort the names with `sorted()`.
3. `var result = categories` and `var skipped: [String] = []`. For each name, in order:
    - `let problem = CategoryName.problem(name)`. When `problem` is not nil and not `.privateData`, append the name to `skipped` and go on.
    - When a category of `result` has `name.lowercased() == thatCategory.name.lowercased()`, in any state, go on. Do not change it.
    - Else append `FilingCategory(id: makeID(), profileID: profileID, name: name, checked: true, removed: false, source: .found)`.
4. Return `CategoryScanResult(categories: result, skippedFolders: skipped.sorted())`.

## Done when

The 4 tests in `CategoryScanTests` pass, and no test that passed before fails.
