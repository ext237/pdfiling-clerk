# CLERK-015-T14: Package intake

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R11
**Files:** `ClerkKit/Sources/ClerkEngine/IntakeScan.swift`
**Tests:** `PackageIntakeTests`, `IntakeScanTests`

## Goal

`IntakeScan.files(of:skipFolders:)` queues a `.rtfd` folder as one file, and never the files inside it.

## Current state

`files(of:skipFolders:)` has a helper `entry(_:profile:)` that accepts only regular files, and two branches: `contentsOfDirectory` when the ingest folder is the archive root, and an enumerator otherwise, which skips directories after checking reserved names. Keep every name, signature and doc comment. Add private helpers in the same file.

Done in ClerkModel: `ConvertibleKind.packageExtensions` (`["rtfd"]`).

## Changes

1. Add `private static func isPackageDocument(_ url: URL, profile: ScanProfile) -> Bool`: true when `url.pathExtension.lowercased()` is in `ConvertibleKind.packageExtensions` and in `profile.extensions`.
2. In `entry(_:profile:)`: also read `.isDirectoryKey`. Accept the URL when either it is a regular file (as now) or `values.isDirectory == true && isPackageDocument(url, profile: profile)`. The other checks stay: not a symbolic link, not an alias, the extension is in `profile.extensions`.
3. In the enumerator branch, when `values.isDirectory == true`: first, when `isPackageDocument(url, profile: profile)`, call `enumerator?.skipDescendants()`, append `entry(url, profile: profile)` when it is not nil, and `continue`. After that, the reserved-name check stays as it is.
4. The `contentsOfDirectory` branch needs no change: it already calls `entry` on each item.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `PackageIntakeTests` and `IntakeScanTests` tests pass, and no test that passed before fails.
