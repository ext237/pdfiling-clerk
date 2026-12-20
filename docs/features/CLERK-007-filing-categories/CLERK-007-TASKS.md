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
| CLERK-007-T01 | Category store | A new profile has the 15 starter categories, checked. Checked and removed states stay after a restart. | CLERK-007-R02, CLERK-007-R20 | CLERK-001-T02 | 45 min | t2 | Draft |
| CLERK-007-T02 | Name checks | `CategoryName.check` refuses unsafe names, more than 60 characters, digit runs, money, and reserved names, and matches existing names ignoring case. | CLERK-007-R09, CLERK-007-R10, CLERK-007-R12, CLERK-007-R13, CLERK-007-R14, CLERK-007-R23 | CLERK-007-T01 | 60 min | t3 | Draft |
| CLERK-007-T03 | Categories in classification | Only checked categories go to the model. A result with an unchecked category is invalid. A new category is added checked. | CLERK-007-R05, CLERK-007-R06, CLERK-007-R07, CLERK-007-R11 | CLERK-007-T02, CLERK-003-T02 | 45 min | t2 | Draft |
| CLERK-007-T04 | Folders on first use | The first PDF of a category creates its folder, or uses a folder with the same name in other case. | CLERK-007-R03, CLERK-007-R04 | CLERK-007-T01, CLERK-004-T07 | 30 min | t2 | Draft |
| CLERK-007-T05 | Found folders | A new top-level folder becomes a checked category. A folder with an unsafe or reserved name is skipped and not indexed. | CLERK-007-R19, CLERK-007-R26 | CLERK-007-T02 | 45 min | t2 | Draft |
| CLERK-007-T06 | Rename | A rename changes the folder in each linked archive root and the index paths, or changes nothing and shows the reason. | CLERK-007-R16, CLERK-007-R17, CLERK-007-R25 | CLERK-007-T05, CLERK-005-T02 | 60 min | t4 | Draft |
| CLERK-007-T07 | Remove and restore | Removal keeps the folder, hides the category, and suspends its rules. Adding the same name restores it. | CLERK-007-R08, CLERK-007-R18, CLERK-007-R24 | CLERK-007-T01, CLERK-008-T01 | 45 min | t2 | Draft |
| CLERK-007-T08 | Locks and choices | Rename and removal are blocked during a run or an undo. Category choices offer only checked categories. | CLERK-007-R21, CLERK-007-R27 | CLERK-007-T06, CLERK-011-T02 | 30 min | t2 | Draft |
| CLERK-007-T09 | Filing Categories screen | The screen lists the categories in one list, with check, add, rename, and remove, with the keyboard only. | CLERK-007-R01, CLERK-007-R15, CLERK-007-R22 | CLERK-007-T08, CLERK-006-T04 | 60 min | t2 | Draft |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
