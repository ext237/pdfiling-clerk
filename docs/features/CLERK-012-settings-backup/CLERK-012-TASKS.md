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
| CLERK-012-T01 | Backup file | `SettingsBackup` makes a backup with no bookmark, no access and watching off; writes and reads it as JSON; refuses a large, newer or invalid file with its first problem; gives the profiles to save after a restore. | CLERK-012-R03, CLERK-012-R04, CLERK-012-R05, CLERK-012-R06, CLERK-012-R07, CLERK-012-R08, CLERK-012-R11, CLERK-012-R12 | CLERK-001-T02 | 30 min | t2 | Ready |
| CLERK-012-T02 | Backup actions | A Backup menu in Settings with Export and Restore; the save panel text; the confirmation with what it replaces; one-step replace that keeps the IDs; no restore while a run holds the lock. Built by the supervisor. | CLERK-012-R01, CLERK-012-R02, CLERK-012-R09, CLERK-012-R10, CLERK-012-R13, CLERK-012-R14, CLERK-012-R15, CLERK-012-R16, CLERK-012-R17 | CLERK-012-T01 | 45 min | t2 | Ready |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Marked the map for milestone 2. Removed retired requirements from **Covers**. | The scope baseline in PROJECT.md puts this feature in milestone 2. Necessity review of the feature. Owner approval: pending. |
| 2026-12-23 | Re-planned as two tasks: the backup file, and the actions in Settings. | The settings store already writes in one step and the run lock exists, so export, validation and restore fit in one file, and the screen and the lock check in another. There are no API keys or hosted-service consent yet: R04 and R13 hold with nothing to remove. |
