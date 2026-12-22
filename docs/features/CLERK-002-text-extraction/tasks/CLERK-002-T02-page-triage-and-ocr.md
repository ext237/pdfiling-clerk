# CLERK-002-T02: Page triage and OCR

`PageTriage.triage(fileAt:ocrPageLimit:)` gives each page its embedded text, `blank`, or Vision OCR text, within the OCR page limit.

**Status:** Ready
**Subtasks:** [SUB1](CLERK-002-T02-SUB1-triage-flow.md), [SUB2](CLERK-002-T02-SUB2-broken-text-rule.md), [SUB3](CLERK-002-T02-SUB3-vision-and-blank-pages.md)
**Feature:** [CLERK-002-FEATURE.md](../CLERK-002-FEATURE.md)
**Type:** feature
**Covers:** CLERK-002-R03, CLERK-002-R06, CLERK-002-R07, CLERK-002-R22, CLERK-002-R23
**Automates:** CLERK-002-Q01 (one mixed PDF), CLERK-002-Q02, CLERK-002-Q03 (small limits), CLERK-002-Q07 step 2
**Depends on:** CLERK-002-T01
**Estimate:** 480 min
**Tier:** t2. The task has no `[security]` requirement and no `S` ID. It adds one public type that CLERK-002-T06 calls, with each signature given here.
**Patterns:** None. The task has no screen.
**Ready check:** reviewer, 2026-12-20. Design check: reviewer, 2026-12-20.

## Goal

The engine gets the text of each page of a PDF, also of a scanned page. OCR runs only on the pages that need it, and only when their count is within the OCR page limit.

## Requirements

**CLERK-002-R03** The app must run Vision OCR only on a nonblank page that has no text or broken text.
**Why:** OCR is slow. Spec section 7.3. Quality target CLERK-N01.

**CLERK-002-R06** When the app finds the first page that needs OCR, the app must first count each page that needs OCR.

**CLERK-002-R07** If more pages need OCR than `ocr_page_limit`, then the app must do no OCR and must report `too_many_ocr_pages`.
**Why:** Spec section 7.4. The owner set the default of 25 pages. The user can change it (spec section 16). The PROJECT.md non-goal describes the default.

**CLERK-002-R22** If no page of a PDF has text after OCR, then the app must report `unreadable`.

**CLERK-002-R23** While the app runs OCR, the interface must continue to respond to user input.
**Why:** Quality target CLERK-N03.

## Current state

- `ClerkKit/Sources/ClerkText/TextExtractor.swift` (Done in CLERK-002-T01): `TextExtractor().extract(fileAt:)` returns `.pages([PageText])`, `.unreadable`, or `.passwordProtected`. A page with text is `.embedded`. A page with only white space is `.none`, with nil text. `PageText(pageNumber:text:textSource:)` and `TextSource` (`embedded`, `ocr`, `blank`, `none`) are in this file. Do not change this file.
- `ClerkKit/Sources/ClerkText/PageTriage.swift`: compiling stubs of the public types of this task, added by the task author. Each body is a stub.
- `ClerkKit/Sources/ClerkText/BlankPageCheck.swift` and `ClerkKit/Sources/ClerkText/BrokenTextCheck.swift`: internal stubs for the two page rules. Each returns `false`.
- `ClerkKit/Tests/ClerkTextTests/PageTriageTests.swift`: the acceptance tests of this task. They compile and fail against the stubs. They use `TestFolder` from `ClerkKit/Tests/ClerkTextTests/TextExtractorTests.swift`.
- `ClerkKit/Package.swift`: no change. PDFKit, Vision, and Core Graphics are system frameworks.

## Changes

- `ClerkKit/Sources/ClerkText/PageTriage.swift` (new; the stub exists): keep each public name, access level, and signature of the stub. Replace each stub body. [src: CLERK-002-T06]
    - `protocol PageTextRecognizer: Sendable` with `func recognizeText(in image: CGImage) throws -> String`. Tests give a fake. [src: CLERK-002-Q07]
    - `struct VisionTextRecognizer: PageTextRecognizer`: runs a `VNRecognizeTextRequest` with `recognitionLevel = .accurate` on `image`, and joins the top candidate of each observation with `"\n"`. When Vision throws, `recognizeText` throws. [src: CLERK-002-R03]
    - `enum PageTriageResult: Equatable, Sendable`: `.pages([PageText])`, `.unreadable`, `.passwordProtected`, and `.tooManyOcrPages`. [src: CLERK-002-R07, CLERK-002-R22]
    - `struct PageTriage: Sendable` with `init(recognizer: any PageTextRecognizer = VisionTextRecognizer())` and `func triage(fileAt url: URL, ocrPageLimit: Int) async -> PageTriageResult`. [src: new]
- `triage` gives this result, in this order: [src: CLERK-002-R03, CLERK-002-R06, CLERK-002-R07, CLERK-002-R22]
    1. Call `TextExtractor().extract(fileAt: url)`. Return `.unreadable` for `.unreadable`, and `.passwordProtected` for `.passwordProtected`. Do not call the recognizer. [src: CLERK-002-R19, CLERK-002-R20]
    2. Mark each page. A page with embedded text that is not broken keeps its `PageText` unchanged. A page with no text, or broken text, that is blank becomes `.blank` with nil text. Each other page needs OCR. [src: CLERK-002-R02, CLERK-002-R03]
    3. Count the pages that need OCR before the first recognizer call. When the count is more than `ocrPageLimit`, return `.tooManyOcrPages` and do not call the recognizer. A count equal to `ocrPageLimit` is allowed. [src: CLERK-002-R06, CLERK-002-R07]
    4. For each page that needs OCR, in page order, render the page to a `CGImage` and call `recognizer.recognizeText(in:)` one time. When the text has a character that is not white space, the page becomes `.ocr` with that text. When the text has only white space, or the call throws, the page becomes `.none` with nil text. [src: CLERK-002-R03, CLERK-002-Q07]
    5. When no page has text, return `.unreadable`. This includes a PDF with only blank pages. Otherwise return `.pages` with one entry for each page, in page order. [src: CLERK-002-R22]
- `triage` runs each render and each recognizer call off the main thread, also when the caller is on the main actor. Mark the work `@concurrent`, or run it in a detached task. [src: CLERK-002-R23]
- `BlankPageCheck.isBlank(_:)` and `BrokenTextCheck.isBroken(_:)`: write each rule. Each rule is a local choice. Change their signatures when the rule needs it. They stay internal. The acceptance tests do not call them. [src: local]
    - A white page must be blank. A page with a text image must not be blank. [src: CLERK-002-Q01]
    - A run of geometric symbols, such as `■◆●▲`, must be broken. `Hi` and `Total due 2026` must not be broken. [src: CLERK-002-Q02]

## Data and examples

A 3-page PDF: page 1 has the text layer `Total due 2026`. Page 2 is white. Page 3 is an image of the words `INVOICE 2026`, with no text layer. `triage(fileAt:ocrPageLimit: 25)` with `VisionTextRecognizer` returns:

```swift
.pages([
    PageText(pageNumber: 1, text: "Total due 2026", textSource: .embedded),
    PageText(pageNumber: 2, text: nil, textSource: .blank),
    PageText(pageNumber: 3, text: "INVOICE 2026", textSource: .ocr),
])
```

The same PDF with 4 scanned pages and `ocrPageLimit: 3` returns `.tooManyOcrPages`, with no recognizer call.

## Errors

- PDFKit cannot open the file: `.unreadable`, with no recognizer call. [src: CLERK-002-R19]
- The PDF needs a password: `.passwordProtected`, with no recognizer call. [src: CLERK-002-R20]
- A page does not render to an image, or the recognizer throws: that page is `.none` with nil text. The triage goes on with the next page. [src: CLERK-002-Q07]
- No page has text after OCR: `.unreadable`. [src: CLERK-002-R22]
- `triage` never throws and writes no log line. CLERK-004 logs the outcome. [src: docs/features/CLERK-004-filing-engine/CLERK-004-FEATURE.md]

## Controls

**Access:** None. The function reads only the file at `url`. The caller opens the security scope of the folder.
**Input:** The PDF is untrusted. Only `TextExtractor` opens it, so a damaged or locked file never reaches the renderer or the recognizer. [src: CLERK-002-R19, CLERK-002-R20]
**Output:** None. The function returns values to Swift callers. It writes no file.
**Data:** Page text is Personal. The code writes no page text to a log, a file, or the console. [src: CLERK-002 feature Data section]
**Limits:** The recognizer gets at most `ocrPageLimit` images for one PDF. Each image has 1,000 to 3,000 pixels on its longer side, also for a very large page. Scale a small page up and a large page down into that range. [src: CLERK-002-R07, new]

## Acceptance tests

**Test file:** `ClerkKit/Tests/ClerkTextTests/PageTriageTests.swift`
**Run:** `swift test --package-path ClerkKit --filter PageTriageTests`

1. `textBlankAndScannedPagesGetTheirSource`
    - Kind: example
    - Automates: CLERK-002-Q01, with one mixed PDF
    - Given: the 3-page PDF of **Data and examples**, and `VisionTextRecognizer`.
    - When: `triage(fileAt:ocrPageLimit: 25)` runs.
    - Then: the sources are `[.embedded, .blank, .ocr]`. Page 1 has `Total due 2026`. Page 2 has nil text. The uppercase text of page 3 has `INVOICE`.
2. `brokenTextLayerGetsOcrAndShortTextDoesNot`
    - Kind: example
    - Automates: CLERK-002-Q02
    - Given: page 1 has a text layer of 10 geometric symbols and an image of `WATER BILL`. Page 2 has the text layer `Hi`. A fake recognizer returns `OCR TEXT`.
    - When: `triage(fileAt:ocrPageLimit: 25)` runs.
    - Then: the result is page 1 `.ocr` with `OCR TEXT`, and page 2 `.embedded` with `Hi`. The recognizer has 1 call.
3. `ocrLimitIsCheckedBeforeAnyOcr`
    - Kind: example
    - Automates: CLERK-002-Q03, with limits 2 and 3
    - Given: 4 pages: scan, text `Statement`, scan, and a scan on a 4000 by 2000 point page. The test runs on the main actor.
    - When: `triage` runs with `ocrPageLimit: 2`, then with `ocrPageLimit: 3`, each with a new fake that returns `A`, `B`, `C`.
    - Then: limit 2 gives `.tooManyOcrPages` and 0 recognizer calls.
    - Then: limit 3 gives `A`, `Statement`, `B`, `C` with the sources `.ocr`, `.embedded`, `.ocr`, `.ocr`. The recognizer has 3 calls, 0 on the main thread. The longest image side is 1,000 to 3,000 pixels.
4. `noTextAfterOcrIsUnreadable`
    - Kind: example
    - Automates: CLERK-002-Q07 step 2
    - Given: a 2-page scan, and a file with the bytes `This is not a PDF file.`.
    - When: the fake throws for both pages. Then it returns `"  \n"` and `""`. Then it throws for page 1 and returns `OK` for page 2. Then the damaged file runs.
    - Then: the first two runs give `.unreadable`. The third gives page 1 `.none` with nil text, and page 2 `.ocr` with `OK`. The damaged file gives `.unreadable`, with 0 recognizer calls.

## Keep working

- `ClerkKit/Tests/ClerkTextTests/TextExtractorTests.swift` and `ClerkKit/Tests/ClerkTextTests/TextSampleTests.swift`: all tests pass, with no change to the files.
- `TextExtractor.extract(fileAt:)` and `TextSample` keep their signatures.

## Not in this task

- The text sample and the `text_ready` result. Done in CLERK-002-T06.
- Deleting temporary files, and the check that the original PDF does not change. Done in CLERK-002-T06.
- The workable-text rules of the first pages. Done in CLERK-002-T05, in milestone 2.
- The text settings on screen. Done in CLERK-002-T07, in milestone 2.

## Questions

None.

## Work log

| Date | What was tried | Result | Next step |
| --- | --- | --- | --- |
