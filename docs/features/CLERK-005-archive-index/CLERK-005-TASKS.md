# CLERK-005-TASKS: Archive index, tags, and duplicate check

The task map for the feature, in build order.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Feature:** [CLERK-005-FEATURE.md](CLERK-005-FEATURE.md)

**Milestone:** 2. Re-plan the Draft rows of this map with the adopted task rules before the first task file of the feature.

## Project facts

- Source folders: `ClerkKit/Sources/<component>/`, as in `docs/project/architecture.md`.
- Test command for `ClerkKit`: `swift test --package-path ClerkKit`. It works with the Command Line Tools and Swift Testing.
- Main component: `ClerkIndex`.
- A **Depends on** cell can name a task of another feature. Build that task first.
- Read these sections of `docs/project/architecture.md` before you start: "Build layout", "Archive index database". They give all the rules of the decision records.

## Tasks

| Task | Title | Result | Covers | Depends on | Estimate | Tier | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CLERK-005-T01 | Index database | A filed PDF is in the SQLite index in the App Group container at once. | CLERK-005-R01, CLERK-005-R06 | CLERK-001-T02 | 60 min | t3 | Draft |
| CLERK-005-T02 | Refresh | A refresh records added, moved, changed, and deleted PDFs in category folders, and keeps each entry when the archive is missing. | CLERK-005-R02, CLERK-005-R03, CLERK-005-R04, CLERK-005-R05, CLERK-005-R22, CLERK-005-R23, CLERK-005-R24 | CLERK-005-T01 | 60 min | t2 | Draft |
| CLERK-005-T03 | Duplicate check | A PDF whose SHA-256 matches a verified entry of its own profile is a duplicate of the entry filed first. | CLERK-005-R17, CLERK-005-R18, CLERK-005-R19, CLERK-005-R20, CLERK-005-R21 | CLERK-005-T02 | 60 min | t2 | Draft |
| CLERK-005-T04 | Tags in the staged copy | Keywords merge with no duplicates. App data is written. Signed or locked PDFs, and failed writes, keep the original bytes. | CLERK-005-R11, CLERK-005-R12, CLERK-005-R13, CLERK-005-R14, CLERK-005-R15, CLERK-005-R16 | CLERK-005-T01 | 60 min | t3 | Draft |
| CLERK-005-T05 | Rebuild | A lost database is rebuilt from app data, filenames, folders, and text, with no model request and no duplicate check meanwhile. | CLERK-005-R07, CLERK-005-R08, CLERK-005-R09, CLERK-005-R10 | CLERK-005-T04 | 60 min | t2 | Draft |
| CLERK-005-T06 | Text of other PDFs | When the queue is empty, entries with no text get their text, with the OCR limit. | CLERK-005-R25 | CLERK-005-T02, CLERK-002-T03 | 45 min | t2 | Draft |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Marked the map for milestone 2. Removed retired requirements from **Covers**. | The scope baseline in PROJECT.md puts this feature in milestone 2. Necessity review of the feature. Owner approval: pending. |
