# CLERK-014-T05: Page rebuild

**Status:** Ready (SUB3: the parts are done)
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R04, CLERK-014-R05
**Files:** `ClerkKit/Sources/ClerkText/ScannedPageRebuild.swift`
**Tests:** `ScannedPageRebuildTests`

## Goal

`ScannedPageRebuild.rebuild` draws one scanned page again into a new one-page PDF: as a smaller JPEG image, with the OCR lines as invisible text, or both.

## Current state

- `ScannedPageRebuild.swift` has `RebuildOptions` and a stub `rebuild(_:facts:options:recognizer:)` that returns nil. Keep the names, the signatures and the doc comments. Do not change `RebuildOptions`.
- `ScannedPageCheck.facts(of:)`, `VisionLineRecognizer`, and `RebuildParts` (`pageImage`, `jpeg`, `drawInvisible`) are done. Use them. `ImageLevel` (ClerkModel) gives `dpi` and `quality`.

## Changes

1. Let `pageRef = page.pageRef` (return nil when nil) and `box = page.bounds(for: .mediaBox)`.
2. Write the new PDF into `NSMutableData` with `CGDataConsumer(data:)` and `var mediaBox = box; CGContext(consumer: consumer, mediaBox: &mediaBox, nil)`. Begin the page with `context.beginPDFPage(nil)`.
3. The page picture:
   - When `options.compress` is false, draw the old page as it is: `context.drawPDFPage(pageRef)`.
   - When `options.compress` is true: `let gray = options.grayscale || !facts.hasColor`; `RebuildParts.pageImage(pageRef, box: box, dpi: options.level.dpi, gray: gray)`, then `RebuildParts.jpeg(image, quality: options.level.quality)`, and `context.draw(jpegImage, in: box)`. Return nil when either is nil.
4. The text: when `options.searchable` is true, the OCR image is the page image of step 3 when there is one, or else `RebuildParts.pageImage(pageRef, box: box, dpi: 300, gray: false)`. `let lines = (try? recognizer.recognizeLines(in: ocrImage)) ?? []`, then `RebuildParts.drawInvisible(lines, in: box, context: context)`.
5. `endPDFPage` and `closePDF`. Then keep the page's rotation: open the data with `PDFDocument(data:)`, set `page(at: 0)?.rotation = page.rotation`, and return `document.dataRepresentation()`. Return nil when a step fails.

Keep `rebuild` under 60 lines; put steps 3 and 4 in private functions.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `ScannedPageRebuildTests` pass, and no test that passed before fails.
