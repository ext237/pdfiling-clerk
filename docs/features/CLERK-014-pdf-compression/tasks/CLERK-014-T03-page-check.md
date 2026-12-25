# CLERK-014-T03: Page check

**Status:** Ready
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R03, CLERK-014-R04
**Files:** `ClerkKit/Sources/ClerkText/ScannedPageCheck.swift`
**Tests:** `ScannedPageCheckTests`

## Goal

`ScannedPageCheck.facts(of:)` tells whether a PDF page is a scanned page, and gives the resolution and the colour of its image.

## Current state

- `ScannedPageCheck.swift` has `ScannedPageFacts` and a stub `facts(of:)` that returns nil. Keep the names, the signatures and the doc comments. Do not change `ScannedPageFacts`.
- `ScanSample.swift` in the tests makes the test PDFs. Read it to see what they hold.

## Changes

1. If `page.string`, with whitespace and newlines trimmed, is not empty, return nil.
2. Get `page.pageRef` (a `CGPDFPage`). Return nil when it is nil.
3. Read the image size: from `pageRef.dictionary`, get the dictionary `Resources`, then from it the dictionary `XObject`. Use `CGPDFDictionaryApplyBlock` to look at each entry: get it as a stream with `CGPDFObjectGetValue(object, .stream, &stream)`, then `CGPDFStreamGetDictionary`. When its name `Subtype` is `Image`, read its integers `Width` and `Height`. Count the images. Return nil unless there is exactly one image.
4. Let `box = page.bounds(for: .mediaBox)`. When `page.rotation` is 90 or 270, the image may be drawn sideways: compare the image to the box with width and height swapped as well, and use the one whose aspect ratio is closer.
5. The image covers the page when `abs(imageWidth / imageHeight - boxWidth / boxHeight) / (boxWidth / boxHeight) < 0.05`. Return nil when it does not.
6. `imageDPI = min(imageWidth / (boxWidth / 72), imageHeight / (boxHeight / 72))`, using the matching width and height of step 4.
7. Colour: draw the page into a small RGB bitmap, 64 pixels wide and with the height of the page's aspect ratio (`CGContext`, `CGColorSpaceCreateDeviceRGB()`, `CGImageAlphaInfo.noneSkipLast`). Fill it white, scale the context to the bitmap size divided by `box.size`, and call `context.drawPDFPage(pageRef)`. Read the bytes from `context.data`. `hasColor` is true when any pixel has `max(r, g, b) - min(r, g, b) > 24`.
8. Return `ScannedPageFacts(imageDPI: imageDPI, hasColor: hasColor)`.

Split the work into small private functions, each one under 40 lines.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `ScannedPageCheckTests` pass, and no test that passed before fails.
