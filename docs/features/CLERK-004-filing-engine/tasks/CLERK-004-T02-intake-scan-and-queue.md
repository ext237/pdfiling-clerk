# CLERK-004-T02: Intake scan and queue

**Status:** Ready
**Feature:** [CLERK-004](../CLERK-004-FEATURE.md)
**Covers:** CLERK-004-R01, CLERK-004-R02, CLERK-004-R05, CLERK-004-R06, CLERK-004-R08, CLERK-004-R10, CLERK-004-R11, CLERK-004-R37, CLERK-004-S02
**Subtasks:** [SUB1](CLERK-004-T02-SUB1-walk-one-profile.md) (walk one profile), [SUB2](CLERK-004-T02-SUB2-queue.md) (replaced by [SUB3](CLERK-004-T02-SUB3-deepest-entries.md) and [SUB4](CLERK-004-T02-SUB4-ready-pdfs.md))

## Goal

`IntakeScan.scan` gives the queue of all enabled profiles: one entry for each PDF, oldest first, with the profile of the deepest ingest folder.

## Setup (supervisor, done before the subtasks)

Stub `ClerkEngine/IntakeScan.swift` and tests `IntakeScanTests.swift`.

## Developer choices

- A copy is complete when the modification time of the PDF is at least 3 seconds old (CLERK-004-R37 leaves the method to the developer).
- The scan skips the archive root of each profile, except the shared root of a profile whose ingest folder is its archive root. The category folders are below the archive root, so they are skipped with it.
- A nested ingest folder of another profile is not skipped: CLERK-004-R08 gives its PDFs to the deepest profile.
- The hold and issue paths come from CLERK-009 (milestone 2). Until then the engine passes an empty set.

## Done when

Both subtasks are Done.
