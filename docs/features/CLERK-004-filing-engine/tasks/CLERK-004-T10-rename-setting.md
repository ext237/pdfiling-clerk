# CLERK-004-T10: Rename files setting and duplicate names

**Status:** Ready
**Feature:** [CLERK-004](../CLERK-004-FEATURE.md)
**Covers:** CLERK-004-R38, CLERK-004-R39
**Files:** `ClerkKit/Sources/ClerkEngine/FilingPipeline.swift`
**Tests:** `FilingPipelineRenameTests`

## Goal

With **Rename files** off, a filed PDF keeps its filename. A duplicate gets the filename of the archived PDF it matches, when **Rename files** is on.

## Current state

- `FilingPipeline.swift` works. `PipelineProfile` has `renameFiles: Bool`.
- The private `determineName(for:classification:pdf:suffix:)` makes the name of each try: a `FilingName` for `.category`, and the PDF's own name with ` (2)`, ` (3)`, and on for `.reserved`.
- It is called in four places: in `process` (the move, and twice in `determineFolderAndName`), and in `moveDuplicate`.
- `moveDuplicate(_:fingerprint:of:profile:)` has the matched `IndexEntry`; its `archivePath` ends with the archived filename.

## Changes

1. Add a private static `numbered(_ name: String, suffix: Int) -> String`: for `suffix == 1` return `name`; else return the name without its extension, then ` (\(suffix))`, then `.pdf`. Use `(name as NSString).deletingPathExtension`.
2. Change the `.reserved` branch of `determineName` to `return Self.numbered(pdf.lastPathComponent, suffix: suffix)`.
3. Add a `rename: Bool` parameter to `determineName`, after `pdf:`. In the `.category` branch, when `rename` is false, return `Self.numbered(pdf.lastPathComponent, suffix: suffix)`. Pass `rename: profile.renameFiles` at each call in `process` and `determineFolderAndName` (`determineFolderAndName` has `profile`).
4. In `moveDuplicate`, the name closure returns `Self.numbered(name, suffix: suffix)`, where `name` is `(match.archivePath as NSString).lastPathComponent` when `profile.renameFiles` is true, else `pdf.lastPathComponent`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `FilingPipelineRenameTests` pass, and no test that passed before fails.
