# CLERK-002-T04: Text sample pages

`TextSample.pages(count:firstPages:workable:)` returns the page numbers of the text sample for each rule of CLERK-002, each page one time, in order.

**Status:** Done
**Feature:** [CLERK-002-FEATURE.md](../CLERK-002-FEATURE.md)
**Type:** feature
**Covers:** CLERK-002-R12, CLERK-002-R13, CLERK-002-R18
**Automates:** CLERK-002-Q05 (page lists only), CLERK-002-Q06 (page lists only)
**Depends on:** CLERK-001-T01
**Estimate:** 30 min
**Tier:** t1. The task changes 2 files, gives the full signature, and gives each input with its output.
**Patterns:** None.
**Ready check:** Review agent, 2026-12-19. Design check: reviewer, 2026-12-19.
**Done record:** 2026-12-20, commit 611c1a2, 37 code lines, 113 test lines, review: Approved with Advisories (no Blocking or Major findings)

## Goal

The engine can ask which pages go into the text sample, from the page count, the `first_pages` setting, and the workable result. The function reads no PDF.

## Requirements

**CLERK-002-R12** When a PDF has `first_pages` + 1 pages or fewer, the text sample must contain all pages.
**Why:** Spec section 7.5. With the default of 3, this is 4 pages or fewer.

**CLERK-002-R13** When a PDF has more than `first_pages` + 1 pages, the text sample must contain the first pages and the last page.
**Why:** Spec section 7.5. The number of first pages is the setting `first_pages`.

- Example: a 40-page PDF with `first_pages` 3 gives pages 1, 2, 3, and 40.

**CLERK-002-R18** The text sample must contain each page one time, in document order.

- Example: a 7-page PDF with the fallback gives pages 1 to 7, one time each.

CLERK-002-T05 covers this rule, and decides when the first pages are workable. This task gives only its page list.

**CLERK-002-R17** If the first pages are not workable, then the text sample must contain the last 6 pages in place of the last page.
**Why:** Spec section 7.5.

The feature's **Data** section limits `first_pages` to 1 to 10, with the default 3.

## Current state

These files exist after CLERK-001-T01:

- `ClerkKit/Package.swift` (added by CLERK-001-T01): the manifest. It has the `ClerkModel` target and the `ClerkModelTests` target. CLERK-001-T02 can add the `ClerkStorage` targets before or after this task.
- `ClerkKit/Sources/ClerkModel/ProfileName.swift` (added by CLERK-001-T01): a public enum with no cases and static functions. Copy this form for `TextSample`.
- `ClerkKit/Tests/ClerkTextTests/TextSampleTests.swift`: the acceptance tests of this task. They do not compile until this task adds `TextSample`.

## Changes

- `ClerkKit/Package.swift` (added by CLERK-001-T01): add the library target `ClerkText`, with `dependencies: ["ClerkModel"]`. Add its product: `.library(name: "ClerkText", targets: ["ClerkText"])`. Add the test target `ClerkTextTests`, with `dependencies: ["ClerkText"]`. Put the new targets after the existing targets, and keep each other target as it is. The "Allowed dependencies" table lets each component import `ClerkModel`. `TextSample` does not use it, but CLERK-002-T01 does. [src: docs/project/architecture.md]
- `ClerkKit/Sources/ClerkText/TextSample.swift` (new): add `public enum TextSample`, with no cases. The file needs no import. [src: CLERK-002-R12, CLERK-002-R13, CLERK-002-R17, CLERK-002-R18]
    - `public static let firstPagesRange: ClosedRange<Int> = 1...10`. [src: docs/features/CLERK-002-text-extraction/CLERK-002-FEATURE.md]
    - `public static let fallbackLastPages = 6`. [src: CLERK-002-R17]
    - `public static func pages(count: Int, firstPages: Int, workable: Bool) -> [Int]`. [src: docs/features/CLERK-002-text-extraction/CLERK-002-TASKS.md]
- Rules of `pages`, in this order: [src: CLERK-002-R12, CLERK-002-R13, CLERK-002-R17, CLERK-002-R18, new]
    1. Page numbers start at 1. The last page is `count`. [src: new]
    2. When `count` is 0 or less, return `[]`. [src: new]
    3. Clamp `firstPages` to `firstPagesRange`: a value below 1 becomes 1, and a value above 10 becomes 10. Call the result `n`. [src: docs/features/CLERK-002-text-extraction/CLERK-002-FEATURE.md, new]
    4. When `count <= n + 1`, return `Array(1...count)`. This rule applies also when `workable` is false. [src: CLERK-002-R12]
    5. When `workable` is true, return the pages `1...n`, then the page `count`. [src: CLERK-002-R13]
    6. When `workable` is false, return the pages `1...n` and the pages `max(1, count - 5)...count`. The two ranges overlap when `count - 5 <= n`. Remove each repeated page. Sort the result in ascending order. [src: CLERK-002-R17, CLERK-002-R18]
- The result is always in ascending order, with no repeated page. Each page is in `1...count`. The result has `n + 6` pages or fewer. [src: CLERK-002-R18]

## Data and examples

| `count` | `firstPages` | `workable` | Result | Rule |
| --- | --- | --- | --- | --- |
| 0 | 3 | true | `[]` | 2 |
| 1 | 3 | true | `[1]` | 4 |
| 3 | 3 | true | `[1, 2, 3]` | 4 |
| 4 | 3 | true | `[1, 2, 3, 4]` | 4 |
| 4 | 3 | false | `[1, 2, 3, 4]` | 4 |
| 5 | 3 | true | `[1, 2, 3, 5]` | 5 |
| 40 | 3 | true | `[1, 2, 3, 40]` | 5 |
| 7 | 5 | true | `[1, 2, 3, 4, 5, 7]` | 5 |
| 7 | 3 | false | `[1, 2, 3, 4, 5, 6, 7]` | 6 |
| 7 | 5 | false | `[1, 2, 3, 4, 5, 6, 7]` | 6 |
| 40 | 3 | false | `[1, 2, 3, 35, 36, 37, 38, 39, 40]` | 6 |
| 12 | 1 | false | `[1, 7, 8, 9, 10, 11, 12]` | 6 |
| 10 | 0 | true | `[1, 10]` | 3 and 5 |
| 40 | 11 | true | `[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 40]` | 3 and 5 |

## Errors

- `count` of 0 or less: returns `[]`. The function does not throw or stop. CLERK-002-T01 reports a PDF with no pages as `unreadable`. [src: new]
- `firstPages` outside 1 to 10: the function clamps it, as in rule 3. The settings screen of CLERK-002-T07 refuses these values before they are saved. [src: docs/features/CLERK-002-text-extraction/CLERK-002-FEATURE.md, new]

## Controls

**Access:** None. The function has no user, no file, and no network access.
**Input:** `firstPages` is clamped to 1 to 10. A `count` of 0 or less gives `[]`. Each result page is in `1...count`. [src: docs/features/CLERK-002-text-extraction/CLERK-002-FEATURE.md]
**Output:** None. The function returns page numbers to the engine and shows nothing.
**Data:** The function gets page numbers only. It never gets the page `text`, which is Personal. [src: docs/features/CLERK-002-text-extraction/CLERK-002-FEATURE.md]
**Limits:** The result has `n + 6` pages or fewer, where `n` is the clamped `firstPages`. So it has 16 pages or fewer for each `count`. [src: CLERK-002-R13, CLERK-002-R17]

## Acceptance tests

**Test file:** `ClerkKit/Tests/ClerkTextTests/TextSampleTests.swift`
**Run:** `swift test --package-path ClerkKit --filter TextSampleTests`

1. `shortPdfsGiveAllPages`
    - Kind: example
    - Automates: CLERK-002-Q05 (the 3-page PDF)
    - Given: the rows of **Data and examples** whose rule is 2 or 4.
    - When: `pages` runs for each row.
    - Then: each result is equal to the result in the row. For example, `(3, 3, true)` gives `[1, 2, 3]`.
2. `workablePdfsGiveFirstPagesAndLastPage`
    - Kind: example
    - Automates: CLERK-002-Q05 (the 40-page PDF), CLERK-002-Q06 (the workable copy and step 2)
    - Given: the rows of **Data and examples** whose rule is 5, or 3 and 5.
    - When: `pages` runs for each row.
    - Then: each result is equal to the result in the row. For example, `(40, 3, true)` gives `[1, 2, 3, 40]`.
3. `fallbackGivesFirstPagesAndLastSixPages`
    - Kind: example
    - Automates: CLERK-002-Q06 (the first PDF and step 2)
    - Given: the rows of **Data and examples** whose rule is 6.
    - When: `pages` runs for each row.
    - Then: each result is equal to the result in the row. For example, `(7, 3, false)` gives `[1, 2, 3, 4, 5, 6, 7]`.
4. `eachSampleIsOrderedUniqueAndInRange`
    - Kind: property
    - Given: 2,000 inputs from a seeded generator in the test file. `count` is -5 to 600, `firstPages` is -2 to 14, and `workable` is random.
    - When: `pages` runs for each input.
    - Then: for `count` 0 or less, the result is `[]`. For example, `(-5, 3, true)` gives `[]`. Else the result is strictly ascending and in `1...count`. It contains `1...min(n, count)` and `count`. It has `n + 6` pages or fewer, where `n` is `firstPages` clamped to 1 to 10.

## Keep working

- `ClerkKit/Tests/ClerkModelTests/ProfileNameTests.swift`: all tests pass, with no change to the file.
- `ClerkKit/Tests/ClerkStorageTests/SettingsStoreTests.swift`: when the manifest has the `ClerkStorageTests` target, all its tests pass, with no change to the file. When the manifest does not have that target yet, this line does not apply.

## Not in this task

- Text extraction with PDFKit. Done in CLERK-002-T01.
- The workable test, the repeated lines, the page-number lines, and `insufficient_text`. Done in CLERK-002-T05.
- The `text_ready` result that holds the sample text. Done in CLERK-002-T06.

## Questions

None.

## Work log

Add a row when a session ends before the task is done, and when an approach fails. The next session reads this log first, so that it does not try a failed approach again.

| Date | What was tried | Result | Next step |
| --- | --- | --- | --- |
