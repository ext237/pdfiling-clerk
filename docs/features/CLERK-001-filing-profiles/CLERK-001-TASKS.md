# CLERK-001-TASKS: Filing profiles and folder access

The task map for the feature, in build order.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Feature:** [CLERK-001-FEATURE.md](CLERK-001-FEATURE.md)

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
| CLERK-001-T01 | Scaffold and profile names | `swift test --package-path ClerkKit` passes, and `ProfileName.validate` refuses an empty name, 41 characters, and a duplicate in other case. | CLERK-001-R03 | None | 45 min | t1 | Done |
| CLERK-001-T02 | Profile store | A saved profile reloads from the App Group container with its defaults. A failed write keeps the last saved profiles. | CLERK-001-R02, CLERK-001-R17, CLERK-001-R28, CLERK-001-R31, CLERK-001-S06 | CLERK-001-T01 | 60 min | t2 | Done |
| CLERK-001-T03 | Folder bookmarks | A bookmark resolves after a restart. A stale bookmark is replaced. A lost, trashed, or unmounted folder is `needs_folder_access`. | CLERK-001-R05, CLERK-001-R06, CLERK-001-R07, CLERK-001-R08, CLERK-001-R23, CLERK-001-R29, CLERK-001-R30, CLERK-001-S01, CLERK-001-S02, CLERK-001-S06 | CLERK-001-T02 | 60 min | t3 | Done |
| CLERK-001-T04 | Access check before each PDF | `FolderAccess.verify(profile)` refuses a profile when either folder is not accessible, and the engine skips it. Builds in milestone 2. | CLERK-001-R32, CLERK-001-S02, CLERK-001-S05 | CLERK-001-T03 | 30 min | t4 | Draft |
| CLERK-001-T05 | Folder rule between profiles | A profile save fails when the profile shares a folder with another profile. A save also fails when a folder is inside the archive root of a profile with separate folders. The message names the other profile. | CLERK-001-R09, CLERK-001-R11, CLERK-001-R36, CLERK-001-S03 | CLERK-001-T03 | 60 min | t3 | Ready |
| CLERK-001-T06 | Linked settings | A linked profile reads the settings of its source at once. A link to a linked profile, or an invalid link, is refused or turned off. | CLERK-001-R13, CLERK-001-R14, CLERK-001-R15, CLERK-001-R24, CLERK-001-R25, CLERK-001-S04 | CLERK-001-T02 | 60 min | t3 | Done |
| CLERK-001-T07 | Remove a profile, and turn off a link | Removing a linked-to profile copies its settings into each linked profile and turns off each link. Turning off a link keeps a copy of the settings. Builds in milestone 2. | CLERK-001-R21, CLERK-001-R27 | CLERK-001-T06 | 45 min | t2 | Draft |
| CLERK-001-T08 | Changes during processing | A profile change during a run waits for the current PDF. Linked profiles create category folders in their own roots. Builds in milestone 2. | CLERK-001-R26, CLERK-001-R34 | CLERK-001-T06, CLERK-004-T07 | 45 min | t2 | Draft |
| CLERK-001-T09 | Profile settings | Settings lists the profiles with create, rename, enable, disable, link, and remove actions. Folders come from the folder picker or from Finder. A folder with no access shows **Choose Folder**. Each control works with the keyboard and VoiceOver. | CLERK-001-R01, CLERK-001-R04, CLERK-001-R12, CLERK-001-R16, CLERK-001-R18, CLERK-001-R19, CLERK-001-R20, CLERK-001-S01, CLERK-001-S02 | CLERK-001-T05, CLERK-006-T04 | 1 day | t3 | Draft |
| CLERK-001-T10 | Profile states on screen | Retired. Merged into CLERK-001-T09. | None. | CLERK-001-T09 | 45 min | t3 | Retired |

**Plan estimate:** Milestone 1 builds 2 open tasks of this map: CLERK-001-T05, CLERK-001-T09. They need 10 agent runs, at 3 runs for each task of `t0` to `t2` and 5 runs for each task of `t3` and `t4`. 3 open tasks build in milestone 2.

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Add CLERK-001-S06 to T02 and CLERK-001-S04 to T06. | The task files already cover these security cases. The owner approved the map update. |
| 2026-12-20 | Add security cases to T03, T04, and T05. | The task files already cover these cases. The owner approved the map update. |
| 2026-12-20 | Re-planned the Draft tasks under the adopted framework rules. Merged small tasks and removed retired requirements. Added the new requirements, and the `S` IDs in **Covers**. Retired CLERK-001-T10. Done tasks did not change. | Necessity review of the feature, and the adopted task rules: larger low-risk tasks, and `S` IDs in the map. Owner approval: pending. |
| 2026-12-20 | Milestone 1 now holds only the core path of the feature. The other open tasks build in milestone 2. | The owner cut milestone 1 to the core path. Owner approval: 2026-12-20. |
