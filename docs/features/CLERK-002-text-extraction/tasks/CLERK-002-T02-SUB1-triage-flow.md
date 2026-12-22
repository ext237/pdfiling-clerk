# CLERK-002-T02-SUB1: Triage flow, OCR limit, and page rendering

**Status:** Ready
**Parent:** [CLERK-002-T02](CLERK-002-T02-page-triage-and-ocr.md)
**Files:** `ClerkKit/Sources/ClerkText/PageTriage.swift`
**Tests:** `ocrLimitIsCheckedBeforeAnyOcr`, `noTextAfterOcrIsUnreadable`

## Goal

`PageTriage.triage(fileAt:ocrPageLimit:)` gives each page of a PDF its embedded text, `blank`, or OCR text. It counts the pages that need OCR first, and runs no OCR when there are more than the limit. OCR and rendering never run on the main thread. `VisionTextRecognizer` stays a stub in this subtask.

## Current state

- `PageTriage.swift` has `PageTextRecognizer`, `VisionTextRecognizer` (stub), `PageTriageResult` (`pages`, `unreadable`, `passwordProtected`, `tooManyOcrPages`), and `struct PageTriage: Sendable` with `recognizer`, `init(recognizer:)`, and a stub `triage`. Keep each name, signature, access level, and doc comment.
- `TextExtractor().extract(fileAt:)` (same module) returns `ExtractionResult`: `.pages([PageText])`, `.unreadable`, or `.passwordProtected`. A page with text has `textSource == .embedded`; a page with no text has `.none` and nil text.
- `PageText(pageNumber:text:textSource:)`; `TextSource` is `embedded`, `ocr`, `blank`, `none`.
- Internal rules in the same module: `BlankPageCheck.isBlank(_ page: PDFPage) -> Bool` and `BrokenTextCheck.isBroken(_ text: String) -> Bool`. Call them; do not change them.

## Changes

1. `triage` body: `await Task.detached { triageOffMain(url, limit, recognizer) }.value`, where `triageOffMain` is a `private static` function that does steps 2 to 6. This keeps all work off the main thread.
2. Call `TextExtractor().extract(fileAt: url)`. `.unreadable` → return `.unreadable`. `.passwordProtected` → return `.passwordProtected`. No recognizer call.
3. Open `PDFDocument(url: url)` to get the `PDFPage` of each page (index `pageNumber - 1`). When it is nil, treat each page that needs OCR as `.none` with nil text.
4. Mark each page, in order:
    - `textSource == .embedded`, text not nil, and `!BrokenTextCheck.isBroken(text)`: keep the `PageText` unchanged.
    - Else, when `BlankPageCheck.isBlank(page)`: `PageText(pageNumber:, text: nil, textSource: .blank)`.
    - Else: the page needs OCR.
5. Count the pages that need OCR. When the count is more than `ocrPageLimit`, return `.tooManyOcrPages` before any render or recognizer call. A count equal to the limit is allowed.
6. For each page that needs OCR, in page order: render it (step 7), then call `recognizer.recognizeText(in:)` once. Text with a character that is not white space or a newline: `.ocr` with that text. Only white space, a throw, or a failed render: `.none` with nil text.
7. Render, in a `private static func render(_ page: PDFPage) -> CGImage?`:
    - `let box = page.bounds(for: .mediaBox)`. `let scale = 2000 / max(box.width, box.height)`. Width and height in pixels: `Int((box.width * scale).rounded())` and the same for height. The longer side is then 2,000 pixels, for each page size.
    - `CGContext` with those pixels, 8 bits per component, `CGColorSpaceCreateDeviceRGB()`, and `CGImageAlphaInfo.premultipliedLast.rawValue`. Fill white, `scaleBy(x: scale, y: scale)`, `translateBy(x: -box.origin.x, y: -box.origin.y)`, `page.draw(with: .mediaBox, to: context)`, then `context.makeImage()`.
8. When no page has `.embedded` or `.ocr` text, return `.unreadable` (also for only blank pages). Else return `.pages` with one entry per page, in page order.
9. `triage` never throws, and writes no log line and no `print`. Delete the line `// Stub of CLERK-002-T02, added by the task author. The developer replaces each body.`
10. Keep each function body under 60 lines; use `private static` helpers.

## Examples

- 4 pages: scan, text `Statement`, scan, scan on a 4000 by 2000 point page. Limit 2: `.tooManyOcrPages`, 0 recognizer calls. Limit 3 with a fake returning `A`, `B`, `C`: pages `A` `.ocr`, `Statement` `.embedded`, `B` `.ocr`, `C` `.ocr`; 3 calls, none on the main thread; each image's longer side is 1,000 to 3,000 pixels.
- A 2-page scan where the recognizer throws for both pages, or returns `"  \n"` and `""`: `.unreadable`. Throws for page 1 and returns `OK` for page 2: page 1 `.none` nil, page 2 `.ocr` `OK`.
- A file with the bytes `This is not a PDF file.`: `.unreadable`, 0 recognizer calls.

## Done when

The tests `ocrLimitIsCheckedBeforeAnyOcr` and `noTextAfterOcrIsUnreadable` pass, and no test that passed before fails.
