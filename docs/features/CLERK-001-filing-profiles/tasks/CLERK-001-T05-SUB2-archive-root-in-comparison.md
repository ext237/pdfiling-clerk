# CLERK-001-T05-SUB2: Give the rule check the archive root

**Status:** Done
**Parent:** [CLERK-001-T05](CLERK-001-T05-folder-layout-rules.md)
**Files:** `ClerkKit/Sources/ClerkModel/FolderLayout.swift`
**Tests:** `FolderLayoutTests`

## Goal

Test 2 of the folder rule must compare the archive roots of the two profiles, also of a shared-root profile. Today `blockingRule` cannot do that: it gets only the ingest folder and the archive part, and the archive part of a shared-root profile is `nil`.

## Current state

In `ClerkKit/Sources/ClerkModel/FolderLayout.swift`:

- `comparisonFolders(_:)` returns the tuple `(ingest: [String], archive: [String]?)`. `archive` is `nil` for a shared-root profile.
- `blockingRule(_:against:)` takes two of these tuples and applies 6 tests in order.
- Test 2 is now wrong. It returns `.archiveSameAsArchive` when both `archive` values are `nil`. That blocks any two shared-root profiles, even with different folders, and the test `layoutCheckIsSymmetricAndIgnoresCaseAndFirmlinks` fails.

## Changes

1. `comparisonFolders(_:)` returns `(ingest: [String], archiveRoot: [String], archive: [String]?)`. `archiveRoot` is always `comparisonComponents(profile.archiveRootPath)`. `ingest` and `archive` stay as they are.
2. Change the type of both parameters of `blockingRule` to the same 3-part tuple.
3. Test 2 becomes exactly this, in place of the two `if` blocks of test 2 that are there now:

    ```swift
    if isSame(checked.archiveRoot, other.archiveRoot) {
        return (.archiveSameAsArchive, false)
    }
    ```

4. Delete the comment lines that start with `// Test 2`, `// The key fix`, `// If both have nil`, `// If one is nil`, and `// This is a tricky case`.
5. The doc comment of `comparisonFolders` becomes exactly: `/// Only a profile with separate folders has an archive part. Test 2 compares the archive roots.`
6. Keep tests 1 and 3 to 6, their order, and each other name, signature, and access level.

## Examples

- Profile S: ingest and archive root `/Users/test/ClerkTest/S`. Profile B: ingest `/Users/test/ClerkTest/B/In`, archive root `/Users/test/ClerkTest/S`. `FolderLayout.check(B, against: [S])` gives one block, `.archiveSameAsArchive`, `isReversed` false.
- Two shared-root profiles `/Users/test/ClerkTest/S1` and `/Users/test/ClerkTest/S2`: no block.

## Done when

All tests in `FolderLayoutTests` pass, and all other tests still pass.
