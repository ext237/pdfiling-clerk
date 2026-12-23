# CLERK-007-T06: Folder mirror

**Status:** Ready
**Feature:** [CLERK-007](../CLERK-007-FEATURE.md)
**Covers:** CLERK-007-R30, CLERK-007-R31
**Files:** `ClerkKit/Sources/ClerkEngine/FolderMirror.swift`
**Tests:** `folderNamesListsTheUsableTopLevelFoldersSorted`, `mergeKeepsTheStateOfEachFolderDropsMissingOnesAndAddsNewOnes`, `starterFoldersAreMadeOnlyInAnArchiveRootWithNoFolder`, `anArchiveRootWithItsOwnFoldersGetsNoStarterFolder`

## Goal

`FolderMirror` makes the category list match the top-level folders of the archive root.

## Current state

- `FolderMirror.swift` has three stub functions. Keep the names, the signatures and the doc comments. Add `private` helpers, each at most 40 lines.
- These work: `CategoryName.problem(_:) -> CategoryNameProblem?` (cases `empty`, `tooLong`, `unsafe`, `privateData`, `reserved`); `FilingCategory(id:profileID:name:checked:removed:source:)`; `CategorySource.found`.

## Changes

`folderNames(in:)`:

1. `let entries = (try? FileManager.default.contentsOfDirectory(at: archiveRoot, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey], options: [.skipsHiddenFiles])) ?? []`.
2. Keep each entry whose `resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])` gives `isDirectory == true` and `isSymbolicLink != true`.
3. Keep each `lastPathComponent` whose `CategoryName.problem(name)` is `nil` or `.privateData`. Return the names `sorted()`.

`merge(folderNames:stored:profileID:makeID:)`: for each name of `folderNames`, in order:

- When a category of `stored` has `category.name.lowercased() == name.lowercased()`, append `FilingCategory(id: category.id, profileID: profileID, name: name, checked: category.checked, removed: false, source: category.source)`. Take the first such category.
- Else append `FilingCategory(id: makeID(), profileID: profileID, name: name, checked: true, removed: false, source: .found)`.

Return the new list. Categories of `stored` with no name in `folderNames` are not in it.

`makeStarterFolders(for:in:)`:

1. When `folderNames(in: archiveRoot)` is not empty, return `[]`.
2. For each category of `stored`, in order: skip it when `removed` is true, or when `CategoryName.problem(category.name)` is not `nil` and not `.privateData`. Else call `try FileManager.default.createDirectory(at: archiveRoot.appendingPathComponent(category.name, isDirectory: true), withIntermediateDirectories: false)` and append the name to the result.
3. Return the names.

## Done when

The 4 tests in `FolderMirrorTests` pass, and no test that passed before fails.
