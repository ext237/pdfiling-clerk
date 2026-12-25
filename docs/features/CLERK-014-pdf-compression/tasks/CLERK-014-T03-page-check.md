# CLERK-014-T03: Page check

**Status:** Ready (SUB3: the parts are done)
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R03, CLERK-014-R04
**Files:** `ClerkKit/Sources/ClerkText/ScannedPageCheck.swift`
**Tests:** `ScannedPageCheckTests`

## Goal

`ScannedPageCheck.facts(of:)` tells whether a PDF page is a scanned page, and gives the resolution and the colour of its image.

## Current state

- `ScannedPageCheck.swift` has `ScannedPageFacts` and a stub `facts(of:)` that returns nil. Keep the names, the signatures and the doc comments. Do not change `ScannedPageFacts`.
- `ScannedPageParts` (done) gives the image size and the colour.
- `ScanSample.swift` in the tests makes the test PDFs. Read it to see what they hold.

## Changes

1. If `page.string`, with whitespace and newlines trimmed, is not empty, return nil.
2. Get `page.pageRef` (a `CGPDFPage`). Return nil when it is nil.
3. `guard let size = ScannedPageParts.imageSize(of: pageRef) else { return nil }`. It is done.
4. Let `box = page.bounds(for: .mediaBox)`. When `page.rotation` is 90 or 270, the image may be drawn sideways: compare the image to the box with width and height swapped as well, and use the one whose aspect ratio is closer.
5. The image covers the page when `abs(imageWidth / imageHeight - boxWidth / boxHeight) / (boxWidth / boxHeight) < 0.05`. Return nil when it does not.
6. `imageDPI = min(imageWidth / (boxWidth / 72), imageHeight / (boxHeight / 72))`, using the matching width and height of step 4.
7. `hasColor = ScannedPageParts.hasColor(pageRef, box: box)`. It is done.
8. Return `ScannedPageFacts(imageDPI: imageDPI, hasColor: hasColor)`.

Split the work into small private functions, each one under 40 lines.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `ScannedPageCheckTests` pass, and no test that passed before fails.
