# CLERK-004-T08: Staged move

**Status:** Ready
**Feature:** [CLERK-004](../CLERK-004-FEATURE.md)
**Covers:** CLERK-004-R18, CLERK-004-R21, CLERK-004-R22, CLERK-004-R23, CLERK-004-R24, CLERK-004-R27, CLERK-004-S03 (move part)
**Subtasks:** [SUB1](CLERK-004-T08-SUB1-file-steps.md) (file steps), [SUB2](CLERK-004-T08-SUB2-move-sequence.md) (replaced by [SUB3](CLERK-004-T08-SUB3-move-steps.md))

## Goal

The engine moves one PDF with an intent record, a verified staged copy in the destination folder, a `staged` record, a publish with no overwrite, a verified and synced copy, the removal of the source, and a result record.

## Setup (supervisor, done before the subtasks)

Stubs `FileSteps.swift` and `StagedMove.swift` in `ClerkEngine`. Tests `FileStepsTests.swift` (with the helpers `EngineTestFolder` and `EngineTestPdf`) and `StagedMoveTests.swift`.

## Developer choices

- The staged copy is `.clerk-staging-<operation ID>.pdf` in the destination folder. The leading dot keeps it out of intake scans and Finder.
- With no tags (milestone 1), `staged_fingerprint` is the source fingerprint (CLERK-004-R22).
- The move also gives the file failures of CLERK-004-T09: `StagedMoveError` says when processing must turn off. The controller (CLERK-006-T02) turns it off.

## Done when

Both subtasks are Done.
