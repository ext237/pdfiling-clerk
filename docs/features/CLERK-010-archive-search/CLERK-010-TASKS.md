# CLERK-010-TASKS: Archive search

The task map for the feature, in build order.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Feature:** [CLERK-010-FEATURE.md](CLERK-010-FEATURE.md)

**Milestone:** 2. Re-plan the Draft rows of this map with the adopted task rules before the first task file of the feature.

## Project facts

- Source folders: `ClerkKit/Sources/<component>/`, as in `docs/project/architecture.md`.
- Test command for `ClerkKit`: `swift test --package-path ClerkKit`. It works with the Command Line Tools and Swift Testing.
- App folder: `App/PDFilingClerk/`. App tasks need Xcode. Xcode 27.3 is installed on the build Mac (preflight, 2026-12-20).
- Test command for app tasks: `xcodebuild test -project App/PDFilingClerk.xcodeproj -scheme PDFilingClerk`.
- Main component: `ClerkIndex and PDFilingClerk`.
- A **Depends on** cell can name a task of another feature. Build that task first.
- Read these sections of `docs/project/architecture.md` before you start: "Build layout", "Archive index database". They give all the rules of the decision records.

## Tasks

| Task | Title | Result | Covers | Depends on | Estimate | Tier | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CLERK-010-T01 | Text query | `SearchService` finds each word in names, data, keywords, and page text, ignoring case and accents, with phrases in quotes. | CLERK-010-R02 | CLERK-005-T02 | 60 min | t2 | Draft |
| CLERK-010-T02 | Filters and dates | The filters match one of several values each. Partial dates and statement periods match the date range. | CLERK-010-R03, CLERK-010-R04, CLERK-010-R18 | CLERK-010-T01 | 60 min | t2 | Draft |
| CLERK-010-T03 | Invoice and claim numbers | An exact number comes first, ignoring case, spaces, and dashes, and keeps leading zeros. | CLERK-010-R06 | CLERK-010-T01 | 45 min | t2 | Draft |
| CLERK-010-T04 | Due dates and amounts | The due date filter and the amount range filter in one currency return the labeled matches. | CLERK-010-R07, CLERK-010-R08 | CLERK-010-T01 | 45 min | t2 | Draft |
| CLERK-010-T05 | Result data and privacy | Each result has its fields, pages, and excerpts. No account number is a search field. No search uses the network. | CLERK-010-R09, CLERK-010-R10, CLERK-010-R14, CLERK-010-R15 | CLERK-010-T01 | 45 min | t3 | Draft |
| CLERK-010-T06 | Search speed | Retired. Each requirement of this task was retired in the necessity review. | None. | CLERK-010-T02 | 45 min | t2 | Retired |
| CLERK-010-T07 | Search window | The window shows the query, the filters, and the results, opens a PDF at its page, and shows each message. | CLERK-010-R01, CLERK-010-R11, CLERK-010-R12, CLERK-010-R13, CLERK-010-R17, CLERK-010-R19, CLERK-010-R20 | CLERK-010-T05, CLERK-006-T04 | 60 min | t2 | Draft |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Marked the map for milestone 2. Removed retired requirements from **Covers**. | The scope baseline in PROJECT.md puts this feature in milestone 2. Necessity review of the feature. Owner approval: pending. |
