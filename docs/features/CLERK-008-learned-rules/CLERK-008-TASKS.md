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
| CLERK-008-T01 | Dates in text | `TextDates` finds dates in text with no model, and the date a date method gives. | CLERK-008-R02, CLERK-008-R15 | None | 45 min | coder | Ready |
| CLERK-008-T02 | Learn a rule | A model filing gives a rule only with terms in the text, no private values, and a date method that finds the same date. | CLERK-008-R01, CLERK-008-R02, CLERK-008-R03, CLERK-008-R04 | CLERK-008-T01 | 45 min | coder | Ready |
| CLERK-008-T03 | Rule store | Rules are saved in `rules.sqlite` in the container. The same issuer and type update the rule and keep its state; retries leave one rule. | CLERK-008-R06, CLERK-008-R07, CLERK-008-R08, CLERK-008-R11, CLERK-008-R14, CLERK-008-R16, CLERK-008-R19, CLERK-008-R22 | None | 45 min | coder | Ready |
| CLERK-008-T04 | Local Rules matching | The active rules of the profile are checked against the text: a match, `no_rule_match`, or `rule_conflict`. | CLERK-008-R15, CLERK-008-R16, CLERK-008-R17, CLERK-008-R18 | CLERK-008-T01 | 30 min | coder | Ready |
| CLERK-008-T05 | Rules in the engine and the mode | Each model filing saves its rule; in Local Rules mode a rule files the PDF with no model, the log gets the rule ID, and the count goes up. Settings > Model chooses the mode. A removed folder suspends its rules. | CLERK-008-R01, CLERK-008-R14, CLERK-008-R19, CLERK-008-R20 | CLERK-008-T02, CLERK-008-T03, CLERK-008-T04 | 60 min | supervisor | Ready |
| CLERK-008-T06 | Sorting Rules page | Settings > Sorting Rules lists, searches, turns off and deletes rules, and assigns a folder to a suspended rule, with no create or edit control. | CLERK-008-R09, CLERK-008-R10, CLERK-008-R11, CLERK-008-R12, CLERK-008-R13, CLERK-008-R21, CLERK-008-R22 | CLERK-008-T05 | 60 min | supervisor | Ready |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Marked the map for milestone 2. Removed retired requirements from **Covers**. | The scope baseline in PROJECT.md puts this feature in milestone 2. Necessity review of the feature. Owner approval: pending. |
| 2026-12-23 | Re-planned into T01 to T06. The app builds the proposed rule from the model's result (issuer, type, tags and date evidence), so the model instructions do not change. | Owner: build the whole feature. A rule from the existing result needs no extra model work and keeps the sorting instructions as they are. |
