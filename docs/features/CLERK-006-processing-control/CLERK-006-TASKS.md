# CLERK-006-TASKS: Processing control and Recent Activity

The task map for the feature, in build order.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Feature:** [CLERK-006-FEATURE.md](CLERK-006-FEATURE.md)

## Project facts

- Source folders: `ClerkKit/Sources/<component>/`, as in `docs/project/architecture.md`.
- Test command for `ClerkKit`: `swift test --package-path ClerkKit`. It works with the Command Line Tools and Swift Testing.
- App folder: `App/PDFilingClerk/`. App tasks need Xcode. Xcode 27.3 is installed on the build Mac (preflight, 2026-12-20).
- Test command for app tasks: `xcodebuild test -project App/PDFilingClerk.xcodeproj -scheme PDFilingClerk`.
- Main component: `ClerkStorage and PDFilingClerk`.
- A **Depends on** cell can name a task of another feature. Build that task first.
- Read these sections of `docs/project/architecture.md` before you start: "Build layout", "Shared state and locks". They give all the rules of the decision records.

## Tasks

| Task | Title | Result | Covers | Depends on | Estimate | Tier | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CLERK-006-T01 | Shared processing state | `ContainerLocation` gives the App Group container URL. `SharedState` starts `off` and writes `state`, `app_running`, and `app_process_id` where `clerk` reads them. | CLERK-006-R01, CLERK-006-R09 | CLERK-001-T02 | 45 min | t4 | Draft |
| CLERK-006-T02 | Processing controller | Start takes the run lock or waits for it. Stop pauses after the current PDF. Quit finishes the PDF first. | CLERK-006-R02, CLERK-006-R03, CLERK-006-R04, CLERK-006-R05, CLERK-006-R10, CLERK-006-R25, CLERK-006-R26, CLERK-006-R27 | CLERK-006-T01, CLERK-011-T02, CLERK-004-T07 | 60 min | t4 | Draft |
| CLERK-006-T03 | Recent Activity store | The store keeps the last 200 events in the container, and adds rows for results, review actions, and undos. Builds in milestone 2. | CLERK-006-R12, CLERK-006-R15, CLERK-006-R24, CLERK-006-S01 | CLERK-001-T02 | 45 min | t3 | Draft |
| CLERK-006-T04 | Main window | `App/PDFilingClerk.xcodeproj` builds the app target with `ClerkKit`. The main window shows Start, the current file, the counts, the new folders, and the files that need attention. Each cause in the Banner table shows its banner, and the banner goes away when the cause ends. | CLERK-006-R06, CLERK-006-R07, CLERK-006-R08, CLERK-006-R20, CLERK-006-R21, CLERK-006-R23 | CLERK-006-T02, CLERK-001-T01 | 90 min | t2 | Draft |
| CLERK-006-T05 | Recent Activity list | The list shows each row with its fields, keeps the scroll position, and shows the file in Finder. Builds in milestone 2. | CLERK-006-R11, CLERK-006-R13, CLERK-006-R14, CLERK-006-R16, CLERK-006-R18, CLERK-006-R19, CLERK-006-R22 | CLERK-006-T03, CLERK-006-T04 | 60 min | t2 | Draft |
| CLERK-006-T06 | Banners | Retired. Merged into CLERK-006-T04. | None. | CLERK-006-T04 | 45 min | t2 | Retired |
| CLERK-006-T07 | Open the Filing Log from a row | Opening a Recent Activity row opens the Filing Log with that entry. Builds in milestone 2, after CLERK-009-T09. | CLERK-006-R17 | CLERK-006-T05, CLERK-009-T09 | 30 min | t2 | Draft |

**Plan estimate:** Milestone 1 builds 3 open tasks of this map: CLERK-006-T01, CLERK-006-T02, CLERK-006-T04. They need 13 agent runs, at 3 runs for each task of `t0` to `t2` and 5 runs for each task of `t3` and `t4`. 3 open tasks build in milestone 2.

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Re-planned the Draft tasks under the adopted framework rules. Merged small tasks and removed retired requirements. Added the new requirements, and the `S` IDs in **Covers**. Retired CLERK-006-T06. Added CLERK-006-T07, which waits for milestone 2. Done tasks did not change. | Necessity review of the feature, and the adopted task rules: larger low-risk tasks, and `S` IDs in the map. Owner approval: pending. |
| 2026-12-20 | Milestone 1 now holds only the core path of the feature. The other open tasks build in milestone 2. | The owner cut milestone 1 to the core path. Owner approval: 2026-12-20. |
