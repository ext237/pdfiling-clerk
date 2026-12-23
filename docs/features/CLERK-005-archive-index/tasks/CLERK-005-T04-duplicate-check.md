# CLERK-005-T04: Duplicate check

**Status:** Ready
**Feature:** [CLERK-005](../CLERK-005-FEATURE.md)
**Covers:** CLERK-005-R17, CLERK-005-R18, CLERK-005-R19, CLERK-005-R20, CLERK-005-R21
**Files:** `ClerkKit/Sources/ClerkIndex/DuplicateCheck.swift`
**Tests:** `DuplicateCheckTests`

## Goal

A PDF whose SHA-256 matches a verified entry of its own profile is a duplicate of the oldest such entry.

## Current state

- `DuplicateCheck.swift` has one stub function that returns nil. Keep the name, the signature, and the doc comment. Add `private` helpers, each at most 40 lines.
- `ArchiveIndex` works: `entries(profileID:byteSize:)` lists the entries whose byte size or original byte size matches, the oldest first; `upsert`, `remove(profileID:path:)`, `setPageTexts(_:profileID:path:)`.
- `PDFFacts.sha256(of:) -> String?`. An entry's file is `archiveRoot.appendingPathComponent(entry.archivePath)`.

## Changes

1. For each `entry` of `try index.entries(profileID: profileID, byteSize: byteSize)`, in order:
   - Skip it unless `entry.currentFingerprint == fingerprint` or `entry.originalFingerprint == fingerprint`.
   - Let `url` be its file, and `onDisk = PDFFacts.sha256(of: url)`.
   - `onDisk == entry.currentFingerprint`: return `entry`.
   - `onDisk == nil`: `try index.remove(profileID: profileID, path: entry.archivePath)`, and go on.
   - Else the file changed: upsert the entry with `currentFingerprint = onDisk`, `byteSize` from `.fileSizeKey`, and `modifiedAt` from `.contentModificationDateKey` (`timeIntervalSince1970`); call `try index.setPageTexts(nil, profileID: profileID, path: entry.archivePath)`; go on.
2. Return nil.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `DuplicateCheckTests` pass, and no test that passed before fails.
