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
| CLERK-010-T01 | Search terms | Words and quoted phrases, folded for case and accents, and their FTS5 phrases. | CLERK-010-R02 | CLERK-005-T02 | 15 min | t2 | Done |
| CLERK-010-T02 | Archive search | Each term matches in the names, filing data, keywords or page text; profile and folder filters; matching pages with excerpts; newest document date first. | CLERK-010-R02, CLERK-010-R03, CLERK-010-R09, CLERK-010-R10 | CLERK-010-T01 | 30 min | t2 | Ready |
| CLERK-010-T03 | Search window | The Search Archive window (toolbar button in the main window): query, profile and folder filters, results, a preview at the first matched page, Open, Show in Finder, and each message. Built by the supervisor. | CLERK-010-R01, CLERK-010-R11, CLERK-010-R12, CLERK-010-R13, CLERK-010-R14, CLERK-010-R17, CLERK-010-R19, CLERK-010-R20 | CLERK-010-T02 | 45 min | t2 | Ready |
| CLERK-010-T04 | More filters | Issuer, document type, document date (partial dates, statement periods) and tag filters. | CLERK-010-R03, CLERK-010-R04, CLERK-010-R18 | CLERK-010-T02 | 45 min | t2 | Draft |
| CLERK-010-T05 | Numbers, due dates and amounts | Invoice and claim numbers, the due date and the amount filters. Needs the model to give these fields (CLERK-003) first. | CLERK-010-R06, CLERK-010-R07, CLERK-010-R08, CLERK-010-R15 | CLERK-010-T04 | 60 min | t2 | Draft |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Marked the map for milestone 2. Removed retired requirements from **Covers**. | The scope baseline in PROJECT.md puts this feature in milestone 2. Necessity review of the feature. Owner approval: pending. |
| 2026-12-23 | Re-planned: T01 to T03 give a text search with profile and folder filters and a window; T04 and T05 keep the other filters. | The index and its page text exist (CLERK-005). A first window the owner can try comes before the fields that the model does not give yet. |
