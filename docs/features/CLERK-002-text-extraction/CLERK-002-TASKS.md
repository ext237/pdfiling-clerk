# CLERK-002-TASKS: Text extraction and OCR

The task map for the feature, in build order.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Feature:** [CLERK-002-FEATURE.md](CLERK-002-FEATURE.md)

## Project facts

- Source folders: `ClerkKit/Sources/<component>/`, as in `docs/project/architecture.md`.
- Test command for `ClerkKit`: `swift test --package-path ClerkKit`. It works with the Command Line Tools and Swift Testing.
- App folder: `App/PDFilingClerk/`. App tasks need Xcode. Xcode 27.3 is installed on the build Mac (preflight, 2026-12-20).
- Test command for app tasks: `xcodebuild test -project App/PDFilingClerk.xcodeproj -scheme PDFilingClerk`.
- Main component: `ClerkText`.
- A **Depends on** cell can name a task of another feature. Build that task first.
- Read these sections of `docs/project/architecture.md` before you start: "Build layout". They give all the rules of the decision records.

## Tasks

| Task | Title | Result | Covers | Depends on | Estimate | Tier | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CLERK-002-T01 | Embedded text | `TextExtractor` returns the text of each page of a text PDF, `unreadable` for a damaged file, and `password_protected` for a locked PDF. | CLERK-002-R01, CLERK-002-R02, CLERK-002-R11, CLERK-002-R19, CLERK-002-R20, CLERK-002-S01 | CLERK-001-T01 | 60 min | t3 | Done |
| CLERK-002-T02 | Page triage and OCR | Each page gets its embedded text, `blank`, or OCR text. OCR runs only on a nonblank page with no text or broken text, and only within the OCR limit. A PDF with no text after OCR is `unreadable`. | CLERK-002-R03, CLERK-002-R06, CLERK-002-R07, CLERK-002-R22, CLERK-002-R23 | CLERK-002-T01 | 480 min | t2 | Ready |
| CLERK-002-T03 | OCR and the OCR limit | Retired. Merged into CLERK-002-T02. | None. | CLERK-002-T02 | 60 min | t2 | Retired |
| CLERK-002-T04 | Text sample pages | `TextSample.pages(count:firstPages:workable:)` returns the page list of each rule, each page one time, in order. | CLERK-002-R12, CLERK-002-R13, CLERK-002-R18 | CLERK-001-T01 | 30 min | t1 | Done |
| CLERK-002-T05 | Workable first pages | Repeated and page-number lines are not counted. Short text with known evidence is workable. A thin fallback gives `insufficient_text`. Builds in milestone 2. | CLERK-002-R14, CLERK-002-R15, CLERK-002-R16, CLERK-002-R17, CLERK-002-R24 | CLERK-002-T04 | 60 min | t2 | Draft |
| CLERK-002-T06 | Result and data safety | `text_ready` holds the page texts and the sample. The original bytes and the temporary folder are unchanged after each outcome. | CLERK-002-R08, CLERK-002-R09, CLERK-002-R10, CLERK-002-R25, CLERK-002-S02, CLERK-002-S03, CLERK-002-S04 | CLERK-002-T02 | 45 min | t3 | Draft |
| CLERK-002-T07 | Text settings on screen | The profile settings show the three text settings, with their limits. A linked profile shows the values of its source. Builds in milestone 2. | CLERK-002-R26 | CLERK-001-T09 | 45 min | t2 | Draft |

**Plan estimate:** Milestone 1 builds 2 open tasks of this map: CLERK-002-T02, CLERK-002-T06. They need 8 agent runs, at 3 runs for each task of `t0` to `t2` and 5 runs for each task of `t3` and `t4`. 2 open tasks build in milestone 2.

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Add CLERK-002-S01 to T01. | The task file already covers this security case. The owner approved the map update. |
| 2026-12-20 | Re-planned the Draft tasks under the adopted framework rules. Merged small tasks and removed retired requirements. Added the new requirements, and the `S` IDs in **Covers**. Retired CLERK-002-T03. Done tasks did not change. | Necessity review of the feature, and the adopted task rules: larger low-risk tasks, and `S` IDs in the map. Owner approval: pending. |
| 2026-12-20 | Milestone 1 now holds only the core path of the feature. The other open tasks build in milestone 2. | The owner cut milestone 1 to the core path. Owner approval: 2026-12-20. |
