# CLERK-002-T09: OCR of named pages for the second read

**Status:** Ready
**Feature:** [CLERK-002](../CLERK-002-FEATURE.md)
**Covers:** PROJECT.md, milestone 3 to-do: second read before needs-review
**Files:** `ClerkKit/Sources/ClerkText/PageTriage.swift`
**Tests:** `theSecondReadPagesAreTheFirstTwoAndTheLastTwo`, `recognizeReadsEachNamedPageWithOcr`

## Goal

`PageTriage` can read named pages again with OCR, also pages that have embedded text, so handwriting on them is found.

## Current state

- `PageTriage.swift` has `PageTriage` with `triage(fileAt:ocrPageLimit:)`, the private `triageOffMain`, and the private static `render(_ page: PDFPage) -> CGImage?`. `recognizer.recognizeText(in: image)` gives the OCR text.
- Two stubs at the end of `PageTriage`: `secondReadPages(pageCount:)` and `recognize(fileAt:pageNumbers:)`. Keep their names, signatures and doc comments. Add `private static` helpers, each at most 40 lines.

## Changes

`secondReadPages(pageCount:)`:

1. Make the list `[1, 2, pageCount - 1, pageCount]`, keep the numbers from 1 to `pageCount`, remove repeats, and sort. A `pageCount` of 0 gives `[]`.

`recognize(fileAt:pageNumbers:)`:

1. As in `triage`, run the work in `Task.detached { ... }.value` with a private static `recognizeOffMain(_ url: URL, _ pageNumbers: [Int], _ recognizer: any PageTextRecognizer) -> [PageText]`.
2. `guard let document = PDFDocument(url: url), !document.isLocked else { return [] }`.
3. For each number in `pageNumbers`, in order: skip it unless `document.page(at: number - 1)` is a page. In an `autoreleasepool`, render it with `render(page)` and run `try? recognizer.recognizeText(in: image)`. Trim the text; when it is not empty, append `PageText(pageNumber: number, text: text, textSource: .ocr)`.
4. Return the list.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The two tests pass, and no test that passed before fails.
