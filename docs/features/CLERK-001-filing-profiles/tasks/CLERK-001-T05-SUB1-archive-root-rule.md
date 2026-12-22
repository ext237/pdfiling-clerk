# CLERK-001-T05-SUB1: Same archive root blocks a shared-root profile too

**Status:** Replaced by SUB2. The doc comments and the changelog line are done.
**Parent:** [CLERK-001-T05](CLERK-001-T05-folder-layout-rules.md)
**Files:** `ClerkKit/Sources/ClerkModel/FolderLayout.swift`, `CHANGELOG.md`
**Tests:** `FolderLayoutTests`

## Goal

`FolderLayout.check` must block two profiles that use the same archive root, also when one of them is a shared-root profile. Today test 2 of the check compares only the archive parts, so a shared-root profile slips through. Also update the doc comments and the changelog.

## Current state

- `ClerkKit/Sources/ClerkModel/FolderLayout.swift` has working code for the folder rule. The private function that returns the first blocked rule applies 6 tests in order. All tests in `FolderLayoutTests` pass except one row.
- A shared-root profile has the same folder as ingest folder and archive root. `comparisonFolders` gives it no archive part (`archive` is `nil`). That stays as it is.
- The failing row: profile S has ingest folder and archive root `/Users/test/ClerkTest/S`. Profile B has ingest folder `/Users/test/ClerkTest/B/In` and archive root `/Users/test/ClerkTest/S`. `FolderLayout.check(B, against: [S])` must give one block: rule `.archiveSameAsArchive`, `isReversed` false.

## Changes

1. In `FolderLayout.swift`, change test 2 only: it is true when the archive root components of B and of A are the same. Compare the archive root of each profile itself, not the archive part, so a shared-root profile counts too. Result: `.archiveSameAsArchive`, `isReversed` false. Keep tests 1 and 3 to 6, their order, and each name, signature, and access level.
2. In `FolderLayout.swift`, set these doc comments exactly:
    - `FolderLayoutRule`: `/// One way to break the folder rule between profiles (CLERK-001-R36).`
    - `FolderLayoutBlock`: `/// A save that the folder rule blocks, with the other profile.`
    - `FolderLayoutBlock.rule`: `/// The broken rule.`
    - `FolderLayoutBlock.isReversed`: `/// True when the rule applies with the two profiles changed: a folder of the checked profile contains a folder of the other profile.`
    - `FolderLayout`: `/// The folder rule between profiles (CLERK-001-R36). No I/O.`
    - `comparisonFolders`: `/// Only a profile with separate folders has an archive part. Test 2 compares the archive roots.`
    - Any other doc comment that names the "Folder layout table" or a "Blocked row": say "the folder rule" instead.
3. In `CHANGELOG.md`, under `## Unreleased`, add this line after the existing line:
    `- Refuse a profile that shares an ingest folder or an archive root with another profile, or takes PDFs from the archive root of another profile.`

## Done when

All tests in `FolderLayoutTests` pass, and all other tests still pass.
