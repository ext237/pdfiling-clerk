# CLERK-014-T05: Page rebuild

**Status:** Ready
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R04, CLERK-014-R05
**Files:** `ClerkKit/Sources/ClerkText/ScannedPageRebuild.swift`
**Tests:** `ScannedPageRebuildTests`

## Goal

`ScannedPageRebuild.rebuild` draws one scanned page again into a new one-page PDF: as a smaller JPEG image, with the OCR lines as invisible text, or both.

## Current state

- `ScannedPageRebuild.swift` has `RebuildOptions` and a stub `rebuild(_:facts:options:recognizer:)` that returns nil. Keep the names, the signatures and the doc comments. Do not change `RebuildOptions`.
- `ScannedPageCheck.facts(of:)` and `VisionLineRecognizer` are done. `ImageLevel` (ClerkModel) gives `dpi` and `quality`.

## Changes

1. Let `pageRef = page.pageRef` (return nil when nil) and `box = page.bounds(for: .mediaBox)`.
2. Write the new PDF into `NSMutableData` with `CGDataConsumer(data:)` and `var mediaBox = box; CGContext(consumer: consumer, mediaBox: &mediaBox, nil)`. Begin the page with `context.beginPDFPage(nil)`.
3. The page picture:
   - When `options.compress` is false, draw the old page as it is: `context.drawPDFPage(pageRef)`.
   - When `options.compress` is true, draw the page into a bitmap that is `box.width / 72 * options.level.dpi` by `box.height / 72 * options.level.dpi` pixels, rounded. Use `CGColorSpaceCreateDeviceGray()` with `CGImageAlphaInfo.none` when `options.grayscale` is true or `facts.hasColor` is false, and else `CGColorSpaceCreateDeviceRGB()` with `CGImageAlphaInfo.noneSkipLast`. Fill it white, set `interpolationQuality = .high`, scale by the bitmap size divided by `box.size`, and `drawPDFPage(pageRef)`. Make a JPEG of the bitmap image with `CGImageDestinationCreateWithData` (type `"public.jpeg"`) and `kCGImageDestinationLossyCompressionQuality: options.level.quality`, then make a `CGImage(jpegDataProviderSource:...)` from the JPEG data, and draw it in `box` of the PDF context.
4. The text: when `options.searchable` is true, make an image of the page for OCR: the bitmap of step 3 when there is one, or else a new RGB bitmap at 300 dpi made the same way. Call `try? recognizer.recognizeLines(in:)`; use `[]` when it throws. For each line:
   - The line's place on the page: `CGRect(x: box.minX + line.box.minX * box.width, y: box.minY + line.box.minY * box.height, width: line.box.width * box.width, height: line.box.height * box.height)`.
   - Make a `CTFont` named `"Helvetica"` with size `place.height`, and a `CTLine` of the text with that font.
   - Get the line's width with `CTLineGetTypographicBounds`. When it is more than 0, scale x by `place.width / width`.
   - `saveGState`, `setTextDrawingMode(.invisible)`, translate to `place.minX, place.minY + place.height * 0.2`, scale x, set `textPosition = .zero`, `CTLineDraw`, `restoreGState`.
5. `endPDFPage` and `closePDF`. Then keep the page's rotation: open the data with `PDFDocument(data:)`, set `page(at: 0)?.rotation = page.rotation`, and return `document.dataRepresentation()`. Return nil when a step fails.

Split the work into small private functions, each one under 40 lines.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `ScannedPageRebuildTests` pass, and no test that passed before fails.
