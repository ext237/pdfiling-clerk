# CLERK-009-TASKS: Filing Log, review, and undo

The task map for the feature, in build order.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Feature:** [CLERK-009-FEATURE.md](CLERK-009-FEATURE.md)

**Milestone:** 2. Re-plan the Draft rows of this map with the adopted task rules before the first task file of the feature.

## Project facts

- Source folders: `ClerkKit/Sources/<component>/`, as in `docs/project/architecture.md`.
- Test command for `ClerkKit`: `swift test --package-path ClerkKit`. It works with the Command Line Tools and Swift Testing.
- App folder: `App/PDFilingClerk/`. App tasks need Xcode. Xcode 27.3 is installed on the build Mac (preflight, 2026-12-20).
- Test command for app tasks: `xcodebuild test -project App/PDFilingClerk.xcodeproj -scheme PDFilingClerk`.
- Main component: `ClerkEngine and PDFilingClerk`.
- A **Depends on** cell can name a task of another feature. Build that task first.
- Read these sections of `docs/project/architecture.md` before you start: "Build layout", "Shared state and locks". They give all the rules of the decision records.

## Tasks

| Task | Title | Result | Covers | Depends on | Estimate | Tier | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CLERK-009-T01 | Issues and filters | `IssueStore` lists log results by profile, date, outcome, issue type, and **On hold**, with path, reason, and status. | CLERK-009-R01, CLERK-009-R02, CLERK-009-R03 | CLERK-004-T04 | 45 min | t2 | Draft |
| CLERK-009-T02 | Holds | A hold stays after a restart, and each run skips its PDF. | CLERK-009-R23 | CLERK-001-T02 | 45 min | t3 | Draft |
| CLERK-009-T03 | Keep and File | One or more selected PDFs are filed with their own details and the changed fields. A PDF with a missing field stays open. | CLERK-009-R09, CLERK-009-R10, CLERK-009-R27, CLERK-009-R28 | CLERK-009-T01, CLERK-004-T08 | 60 min | t3 | Draft |
| CLERK-009-T04 | Delete the PDF | Only the named PDF goes to the Trash. The archived match stays. The log and the index show the result. | CLERK-009-R11, CLERK-009-R12, CLERK-009-R13 | CLERK-009-T01, CLERK-005-T02 | 45 min | t4 | Draft |
| CLERK-009-T05 | Do Nothing and actions | Each issue type offers only the actions in the Actions table. An open issue stays out of each run. | CLERK-009-R08, CLERK-009-R14, CLERK-009-R15 | CLERK-009-T01 | 30 min | t2 | Draft |
| CLERK-009-T06 | Undo Filing | Undo takes the undo lock, waits for the run lock, verifies the PDF, writes an intent and a hold, and moves the PDF back. | CLERK-009-R16, CLERK-009-R17, CLERK-009-R18, CLERK-009-R19, CLERK-009-R20, CLERK-009-R21, CLERK-009-R30 | CLERK-009-T02, CLERK-011-T02 | 60 min | t4 | Draft |
| CLERK-009-T07 | Undo recovery | At the start of a run, an interrupted undo is completed or reversed. | CLERK-009-R22 | CLERK-009-T06 | 45 min | t4 | Draft |
| CLERK-009-T08 | Release and undo actions | **Release Hold** removes the hold and leaves processing off. Only `filed` entries at their path offer **Undo Filing**. | CLERK-009-R24, CLERK-009-R29 | CLERK-009-T06 | 30 min | t2 | Draft |
| CLERK-009-T09 | Filing Log window | The window shows the filters, the details with the preview, both PDFs of a duplicate, and opens an entry from another window. | CLERK-009-R04, CLERK-009-R05, CLERK-009-R06, CLERK-009-R07, CLERK-009-R25, CLERK-009-R26 | CLERK-009-T05, CLERK-006-T04 | 60 min | t2 | Draft |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Marked the map for milestone 2. Removed retired requirements from **Covers**. | The scope baseline in PROJECT.md puts this feature in milestone 2. Necessity review of the feature. Owner approval: pending. |
