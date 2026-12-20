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
| CLERK-002-T01 | Embedded text | `TextExtractor` returns the text of each page of a text PDF, `unreadable` for a damaged file, and `password_protected` for a locked PDF. | CLERK-002-R01, CLERK-002-R02, CLERK-002-R11, CLERK-002-R19, CLERK-002-R20 | CLERK-001-T01 | 60 min | t3 | Ready |
| CLERK-002-T02 | Blank and broken pages | A white page is `blank`. A page whose text is mostly symbols is broken and needs OCR. | CLERK-002-R04, CLERK-002-R05 | CLERK-002-T01 | 45 min | t2 | Draft |
| CLERK-002-T03 | OCR and the OCR limit | Scanned pages get Vision text. More pages than `ocr_page_limit` gives `too_many_ocr_pages`. A failed page is `none`. | CLERK-002-R03, CLERK-002-R06, CLERK-002-R07, CLERK-002-R21, CLERK-002-R22, CLERK-002-R23 | CLERK-002-T02 | 60 min | t2 | Draft |
| CLERK-002-T04 | Text sample pages | `TextSample.pages(count:firstPages:workable:)` returns the page list of each rule, each page one time, in order. | CLERK-002-R12, CLERK-002-R13, CLERK-002-R18 | CLERK-001-T01 | 30 min | t1 | Done |
| CLERK-002-T05 | Workable first pages | Repeated and page-number lines are not counted. Short text with known evidence is workable. A thin fallback gives `insufficient_text`. | CLERK-002-R14, CLERK-002-R15, CLERK-002-R16, CLERK-002-R17, CLERK-002-R24 | CLERK-002-T04 | 60 min | t2 | Draft |
| CLERK-002-T06 | Result and data safety | `text_ready` holds the page texts and the sample. The original bytes and the temporary folder are unchanged after each outcome. | CLERK-002-R08, CLERK-002-R09, CLERK-002-R10, CLERK-002-R25 | CLERK-002-T05 | 45 min | t3 | Draft |
| CLERK-002-T07 | Text settings on screen | The profile settings show the three text settings, with their limits. A linked profile shows the values of its source. | CLERK-002-R26 | CLERK-001-T09 | 45 min | t2 | Draft |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
