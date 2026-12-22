# CLERK-008-TASKS: Learned rules and Local Rules mode

The task map for the feature, in build order.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Feature:** [CLERK-008-FEATURE.md](CLERK-008-FEATURE.md)

**Milestone:** 2. Re-plan the Draft rows of this map with the adopted task rules before the first task file of the feature.

## Project facts

- Source folders: `ClerkKit/Sources/<component>/`, as in `docs/project/architecture.md`.
- Test command for `ClerkKit`: `swift test --package-path ClerkKit`. It works with the Command Line Tools and Swift Testing.
- App folder: `App/PDFilingClerk/`. App tasks need Xcode. Xcode 27.3 is installed on the build Mac (preflight, 2026-12-20).
- Test command for app tasks: `xcodebuild test -project App/PDFilingClerk.xcodeproj -scheme PDFilingClerk`.
- Main component: `ClerkClassify`.
- A **Depends on** cell can name a task of another feature. Build that task first.
- Read these sections of `docs/project/architecture.md` before you start: "Build layout", "Model clients", "Shared state and locks". They give all the rules of the decision records.

## Tasks

| Task | Title | Result | Covers | Depends on | Estimate | Tier | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CLERK-008-T01 | Rule store | Rules are saved in the App Group container with their state, and reload after a restart. | CLERK-008-R08 | CLERK-001-T02 | 45 min | t3 | Draft |
| CLERK-008-T02 | Learn a rule | After a model filing, a rule is saved only when its terms are in the text, with no private values and no full text. | CLERK-008-R01, CLERK-008-R02, CLERK-008-R03, CLERK-008-R04 | CLERK-008-T01, CLERK-004-T07 | 60 min | t3 | Draft |
| CLERK-008-T03 | Update and duplicates | A rule with the same issuer and type replaces the saved terms and keeps the state. Retries leave one rule. | CLERK-008-R06, CLERK-008-R07 | CLERK-008-T02 | 30 min | t2 | Draft |
| CLERK-008-T04 | Local Rules matching | Local Rules files a matching PDF with its rule, and reports `no_rule_match` or `rule_conflict` otherwise. | CLERK-008-R14, CLERK-008-R15, CLERK-008-R16, CLERK-008-R17, CLERK-008-R18, CLERK-008-R19 | CLERK-008-T03 | 60 min | t2 | Draft |
| CLERK-008-T05 | Category changes in rules | A rule shows the new name of a renamed category. **Assign Category** makes a suspended rule active. | CLERK-008-R20, CLERK-008-R22 | CLERK-008-T01, CLERK-007-T07 | 30 min | t2 | Draft |
| CLERK-008-T06 | Sorting Rules screen | The screen lists, searches, turns off, and deletes rules, with no create or edit control. | CLERK-008-R09, CLERK-008-R10, CLERK-008-R11, CLERK-008-R12, CLERK-008-R13, CLERK-008-R21 | CLERK-008-T05, CLERK-006-T04 | 60 min | t2 | Draft |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Marked the map for milestone 2. Removed retired requirements from **Covers**. | The scope baseline in PROJECT.md puts this feature in milestone 2. Necessity review of the feature. Owner approval: pending. |
