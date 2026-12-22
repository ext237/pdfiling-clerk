# CLERK-002-T02-SUB3: Vision OCR and the blank-page rule

**Status:** Ready
**Parent:** [CLERK-002-T02](CLERK-002-T02-page-triage-and-ocr.md)
**Files:** `ClerkKit/Sources/ClerkText/PageTriage.swift`, `ClerkKit/Sources/ClerkText/BlankPageCheck.swift`
**Tests:** `textBlankAndScannedPagesGetTheirSource`

## Goal

`VisionTextRecognizer` reads the text in a page image with Vision OCR, on the Mac. `BlankPageCheck.isBlank(_:)` says when a page has no visible content, so it gets no OCR.

## Current state

- `PageTriage.swift`: `public struct VisionTextRecognizer: PageTextRecognizer` with `public init()` and `public func recognizeText(in image: CGImage) throws -> String`, a stub that returns `""`. Everything else in the file works: do not change it.
- `BlankPageCheck.swift`: `enum BlankPageCheck` (internal) with `static func isBlank(_ page: PDFPage) -> Bool`, a stub that returns `false`. It imports `Foundation` and `PDFKit`.

## Changes

1. `PageTriage.swift`: add `import Vision`. Body of `recognizeText(in:)`:
    - `let request = VNRecognizeTextRequest()`, `request.recognitionLevel = .accurate`.
    - `try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])`. A Vision error passes up (the function throws).
    - Return `(request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")`.
2. `BlankPageCheck.swift`: add `import CoreGraphics`. Body of `isBlank(_:)`:
    - `let box = page.bounds(for: .mediaBox)`. `let scale = 500 / max(box.width, box.height)`. Pixel width and height: `max(1, Int((box.width * scale).rounded()))`, the same for height.
    - A gray `CGContext`: 8 bits per component, bytes per row = width, `CGColorSpaceCreateDeviceGray()`, `CGImageAlphaInfo.none.rawValue`. When it cannot be made, return `false`.
    - Fill white (`setFillColor(gray: 1, alpha: 1)`, fill the whole rect), `scaleBy(x: scale, y: scale)`, `translateBy(x: -box.origin.x, y: -box.origin.y)`, `page.draw(with: .mediaBox, to: context)`.
    - Read the bytes from `context.data` (width × height bytes). Count the pixels with a value below `200`. Return `true` when that count is less than `20`, else `false`.
3. Change the doc comment of `BlankPageCheck` to: `/// Decides if a page is blank: fewer than 20 dark pixels when the page is drawn at 500 pixels on its longer side.`
4. No `print`, no force unwrap.

## Example

A 3-page PDF: page 1 text layer `Total due 2026`, page 2 white, page 3 an image of `INVOICE 2026` with no text layer. `triage(fileAt:ocrPageLimit: 25)` with `VisionTextRecognizer()` gives sources `[.embedded, .blank, .ocr]`; page 2 has nil text; page 3's text, uppercased, contains `INVOICE`.

## Done when

The test `textBlankAndScannedPagesGetTheirSource` passes, and no test that passed before fails.
