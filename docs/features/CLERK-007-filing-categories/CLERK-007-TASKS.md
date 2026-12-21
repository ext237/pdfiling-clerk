# CLERK-007-TASKS: Filing categories

The task map for the feature, in build order.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Feature:** [CLERK-007-FEATURE.md](CLERK-007-FEATURE.md)

## Project facts

- Source folders: `ClerkKit/Sources/<component>/`, as in `docs/project/architecture.md`.
- Test command for `ClerkKit`: `swift test --package-path ClerkKit`. It works with the Command Line Tools and Swift Testing.
- App folder: `App/PDFilingClerk/`. App tasks need Xcode. Xcode 27.3 is installed on the build Mac (preflight, 2026-12-20).
- Test command for app tasks: `xcodebuild test -project App/PDFilingClerk.xcodeproj -scheme PDFilingClerk`.
- Main component: `ClerkStorage and ClerkEngine`.
- A **Depends on** cell can name a task of another feature. Build that task first.
- Read these sections of `docs/project/architecture.md` before you start: "Build layout", "Shared state and locks". They give all the rules of the decision records.

## Tasks

| Task | Title | Result | Covers | Depends on | Estimate | Tier | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CLERK-007-T01 | Category list and folders | A new profile gets the 15 starter categories, checked. The app keeps the unchecked and removed states when it scans the archive root again. The first PDF of a category creates its folder, or uses an existing folder with the same name, ignoring case. | CLERK-007-R02, CLERK-007-R03, CLERK-007-R04, CLERK-007-R20 | CLERK-001-T02, CLERK-004-T07 | 90 min | t2 | Draft |
| CLERK-007-T02 | Name checks | `CategoryName.check` refuses unsafe names, more than 60 characters, digit runs, money, and reserved names, and matches existing names. The match ignores case, spaces, hyphens, underscores, a final "s", and filler words. | CLERK-007-R09, CLERK-007-R10, CLERK-007-R12, CLERK-007-R13, CLERK-007-R14, CLERK-007-R23, CLERK-007-R28, CLERK-007-R29, CLERK-007-S01, CLERK-007-S02, CLERK-007-S03 | CLERK-007-T01 | 60 min | t3 | Draft |
| CLERK-007-T03 | Categories in classification | Only checked categories go to the model. A result with an unchecked category is invalid. A new category is added checked. | CLERK-007-R05, CLERK-007-R06, CLERK-007-R07, CLERK-007-R11 | CLERK-007-T02, CLERK-003-T02 | 45 min | t2 | Draft |
| CLERK-007-T04 | Folders on first use | Retired. Merged into CLERK-007-T01. | None. | CLERK-007-T01, CLERK-004-T07 | 30 min | t2 | Retired |
| CLERK-007-T05 | Found folders | A new top-level folder becomes a checked category. A folder with an unsafe or reserved name is skipped and not indexed. | CLERK-007-R19, CLERK-007-R26 | CLERK-007-T02 | 45 min | t2 | Draft |
| CLERK-007-T06 | Rename | A rename changes the folder in each linked archive root and the index paths, or changes nothing and shows the reason. Builds in milestone 2. | CLERK-007-R16, CLERK-007-R17, CLERK-007-R25, CLERK-007-S04 | CLERK-007-T05 | 60 min | t4 | Draft |
| CLERK-007-T07 | Remove a category | Removal keeps the folder, hides the category, and suspends its rules. Builds in milestone 2, after CLERK-008-T01. | CLERK-007-R08, CLERK-007-R18 | CLERK-007-T01, CLERK-008-T01 | 45 min | t2 | Draft |
| CLERK-007-T08 | Locks | Rename and removal are blocked during a run or an undo. Builds in milestone 2. | CLERK-007-R21 | CLERK-007-T06, CLERK-011-T02 | 30 min | t2 | Draft |
| CLERK-007-T09 | Filing Categories screen | The screen lists the categories in one list, with check, add, rename, and remove, with the keyboard only. Builds in milestone 2. | CLERK-007-R01, CLERK-007-R15, CLERK-007-R22 | CLERK-007-T08, CLERK-006-T04 | 60 min | t2 | Draft |

**Plan estimate:** Milestone 1 builds 4 open tasks of this map: CLERK-007-T01, CLERK-007-T02, CLERK-007-T03, CLERK-007-T05. They need 14 agent runs, at 3 runs for each task of `t0` to `t2` and 5 runs for each task of `t3` and `t4`. 4 open tasks build in milestone 2.

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Re-planned the Draft tasks under the adopted framework rules. Merged small tasks and removed retired requirements. Added the new requirements, and the `S` IDs in **Covers**. CLERK-007-T06 no longer waits for CLERK-005-T02: the index refresh follows a moved PDF (CLERK-005-R05). Retired CLERK-007-T04. CLERK-007-T07 waits for milestone 2. Done tasks did not change. | Necessity review of the feature, and the adopted task rules: larger low-risk tasks, and `S` IDs in the map. Owner approval: pending. |
| 2026-12-20 | Milestone 1 now holds only the core path of the feature. The other open tasks build in milestone 2. | The owner cut milestone 1 to the core path. Owner approval: 2026-12-20. |
| 2026-12-20 | CLERK-007-T02 also covers CLERK-007-R28 and R29. | The owner added the name variant check to milestone 1. Owner approval: 2026-12-20. |
