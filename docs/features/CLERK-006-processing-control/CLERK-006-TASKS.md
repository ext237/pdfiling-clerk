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
| CLERK-006-T03 | Recent Activity store | The store keeps the last 200 events in the container, and adds rows for results, review actions, and undos. | CLERK-006-R12, CLERK-006-R15, CLERK-006-R24 | CLERK-001-T02 | 45 min | t3 | Draft |
| CLERK-006-T04 | Main window | `App/PDFilingClerk.xcodeproj` builds the app target with `ClerkKit`. The main window shows Start, the current file, the counts, the new folders, and the files that need attention. | CLERK-006-R06, CLERK-006-R07, CLERK-006-R08, CLERK-006-R23 | CLERK-006-T02, CLERK-001-T01 | 60 min | t2 | Draft |
| CLERK-006-T05 | Recent Activity list | The list shows each row with its fields, keeps the scroll position, opens the Filing Log, and shows the file in Finder. | CLERK-006-R11, CLERK-006-R13, CLERK-006-R14, CLERK-006-R16, CLERK-006-R17, CLERK-006-R18, CLERK-006-R19, CLERK-006-R22 | CLERK-006-T03, CLERK-006-T04 | 60 min | t2 | Draft |
| CLERK-006-T06 | Banners | Each cause in the Banner table shows its banner text, and the banner goes away when the cause ends. | CLERK-006-R20, CLERK-006-R21 | CLERK-006-T04 | 45 min | t2 | Draft |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
