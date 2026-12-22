# CLERK-012-TASKS: Settings backup and restore

The task map for the feature, in build order.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Feature:** [CLERK-012-FEATURE.md](CLERK-012-FEATURE.md)

**Milestone:** 2. Re-plan the Draft rows of this map with the adopted task rules before the first task file of the feature.

## Project facts

- Source folders: `ClerkKit/Sources/<component>/`, as in `docs/project/architecture.md`.
- Test command for `ClerkKit`: `swift test --package-path ClerkKit`. It works with the Command Line Tools and Swift Testing.
- App folder: `App/PDFilingClerk/`. App tasks need Xcode. Xcode 27.3 is installed on the build Mac (preflight, 2026-12-20).
- Test command for app tasks: `xcodebuild test -project App/PDFilingClerk.xcodeproj -scheme PDFilingClerk`.
- Main component: `ClerkStorage`.
- A **Depends on** cell can name a task of another feature. Build that task first.
- Read these sections of `docs/project/architecture.md` before you start: "Build layout", "Shared state and locks". They give all the rules of the decision records.

## Tasks

| Task | Title | Result | Covers | Depends on | Estimate | Tier | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CLERK-012-T01 | Export | `BackupService.export` writes one JSON file with each field and no secret, consent, text, index, or log, or no file on failure. | CLERK-012-R02, CLERK-012-R03, CLERK-012-R04, CLERK-012-R05, CLERK-012-R15 | CLERK-001-T02, CLERK-008-T01 | 60 min | t3 | Draft |
| CLERK-012-T02 | Validation | A file that is too large, newer, or outside the limits is refused with its first error, and no setting changes. | CLERK-012-R06, CLERK-012-R07, CLERK-012-R08 | CLERK-012-T01 | 45 min | t3 | Draft |
| CLERK-012-T03 | Restore | A restore replaces each setting in one step, keeps the IDs, and resets folders, keys, watch, and consent, or changes nothing. | CLERK-012-R11, CLERK-012-R12, CLERK-012-R13, CLERK-012-R16, CLERK-012-R17 | CLERK-012-T02, CLERK-011-T07 | 60 min | t4 | Draft |
| CLERK-012-T04 | Restore blocked during work | A restore is refused during a run, a pause, or an undo, with its text. | CLERK-012-R10 | CLERK-012-T03, CLERK-011-T02 | 30 min | t2 | Draft |
| CLERK-012-T05 | Backup actions on screen | Settings shows **Export Settings Backup** and **Restore Settings Backup**, the save panel text, and the confirmation text. | CLERK-012-R01, CLERK-012-R09, CLERK-012-R14 | CLERK-012-T04, CLERK-006-T04 | 45 min | t2 | Draft |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Marked the map for milestone 2. Removed retired requirements from **Covers**. | The scope baseline in PROJECT.md puts this feature in milestone 2. Necessity review of the feature. Owner approval: pending. |
