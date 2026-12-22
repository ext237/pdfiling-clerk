# CLERK-002-T01: Embedded text

`TextExtractor.extract(fileAt:)` returns the embedded text of each page of a PDF, `unreadable` for a damaged file, and `password_protected` for a locked PDF.

**Status:** Done
**Feature:** [CLERK-002-FEATURE.md](../CLERK-002-FEATURE.md)
**Type:** feature
**Covers:** CLERK-002-R01, CLERK-002-R02, CLERK-002-R11, CLERK-002-R19, CLERK-002-R20, CLERK-002-S01
**Automates:** CLERK-002-Q01 (text PDF only), CLERK-002-Q07 (corrupted, protected, and print-blocked PDFs only), CLERK-002-S01 (generated damaged files only)
**Depends on:** CLERK-001-T01
**Estimate:** 60 min
**Tier:** t3. The task covers the `[security]` requirement CLERK-002-R19: each PDF in an ingest folder is untrusted input.
**Patterns:** None.
**Invariants:** For each PDF that opens with no password and has N pages, the result has exactly N page entries, with page numbers 1 to N in order. A file that PDFKit cannot open is always `unreadable`, never `password_protected`, and never stops the process.
**Ready check:** Review agent (reviewer-t3), 2026-12-20. Design check: reviewer-t3, 2026-12-20.
**Done record:** 2026-12-20, commit d83c78d, 93 code lines, 217 test lines, .agents/runs/CLERK-002-T01/, review: Approved (no findings), security: no findings


## Goal

The engine can give a PDF file to `TextExtractor` and get the embedded text of each page. A damaged file gives `unreadable`. A PDF that needs a password gives `password_protected`. Blank-page and broken-text tests and OCR come in later tasks.

## Requirements

**CLERK-002-R01** When the engine prepares a PDF, the app must try PDFKit text extraction on each page.

**CLERK-002-R02** The app must reuse the embedded text of a page that has readable text, also text from an earlier OCR.

**CLERK-002-R11** The app must use the same text extraction for each classification mode.

**CLERK-002-R19** [security] If PDFKit cannot open a PDF, then the app must report `unreadable` and must not run OCR.

**CLERK-002-R20** If a PDF needs a password to open, then the app must report `password_protected`.

- A PDF that opens with no password, but limits printing or changes, is not password-protected.

**CLERK-002-S01** Crafted PDF input. Expected: the app does not stop or hang. Each file reports `unreadable` or `text_ready`. OCR of the large page uses a limited render size.

This task tests only the first two sentences of S01, with generated damaged files. CLERK-002-T03 limits the OCR render size.

## Current state

- `ClerkKit/Package.swift`: has the `ClerkText` target, with `dependencies: ["ClerkModel"]`, and the `ClerkTextTests` target. This task does not change the manifest. PDFKit, Core Graphics, and Core Text are system frameworks, so no package is added.
- `ClerkKit/Sources/ClerkText/TextSample.swift`: the page list of the text sample (CLERK-002-T04). Do not change it.
- `ClerkKit/Sources/ClerkText/TextExtractor.swift`: the scaffold that the task author added with the tests. It has the public types below, and `extract(fileAt:)` returns `.pages([])`. The developer changes this file.
- `ClerkKit/Tests/ClerkTextTests/TextExtractorTests.swift`: the acceptance tests of this task. They compile, and 4 tests fail on the scaffold.

## Changes

- `ClerkKit/Sources/ClerkText/TextExtractor.swift`: keep each public name and signature of the scaffold. [src: new]
    - `public enum TextSource: String`, with the cases `embedded`, `ocr`, `blank`, and `none`. This task gives only `embedded` and `none`. [src: docs/features/CLERK-002-text-extraction/CLERK-002-FEATURE.md]
    - `public struct PageText`, with `pageNumber: Int`, `text: String?`, and `textSource: TextSource`. [src: docs/features/CLERK-002-text-extraction/CLERK-002-FEATURE.md]
    - `public enum ExtractionResult`, with the cases `pages([PageText])`, `unreadable`, and `passwordProtected`. The case `passwordProtected` is the outcome code `password_protected`. [src: CLERK-002-R19, CLERK-002-R20]
    - `public struct TextExtractor: Sendable`, with `public init()` and `public func extract(fileAt url: URL) -> ExtractionResult`. [src: CLERK-002-R01]
- Add `import PDFKit` to the file. Rules of `extract(fileAt:)`, in this order: [src: CLERK-002-R01, CLERK-002-R02, CLERK-002-R19, CLERK-002-R20]
    1. Open the file with `PDFDocument(url:)`. When the result is nil, return `.unreadable`. A missing file, an empty file, and bytes that are not a PDF all give nil. [src: CLERK-002-R19]
    2. When `isLocked` is true, return `.passwordProtected`. Do not try a password. A PDF with only an owner password opens with no password, so `isLocked` is false, and rule 4 applies. [src: CLERK-002-R20]
    3. When `pageCount` is 0, return `.unreadable`. The task author chose this: PDFKit opened the file, but a PDF with no pages has no text to read, and CLERK-002-R19 gives `unreadable` for a file that PDFKit cannot read. [src: CLERK-002-R19, new]
    4. Else return `.pages`, with one `PageText` for each page index 0 to `pageCount - 1`, in order. `pageNumber` is the index + 1. [src: CLERK-002-R01]
    5. For each page, read `PDFPage.string`. A nil page, or a nil string, counts as the empty string. [src: CLERK-002-R01]
    6. When the string has 1 or more characters that are not in `CharacterSet.whitespacesAndNewlines`, set `text` to the string, unchanged, and `textSource` to `.embedded`. Text that an earlier OCR wrote into the PDF is embedded text too. [src: CLERK-002-R02]
    7. Else set `text` to nil and `textSource` to `.none`. CLERK-002-T02 changes such pages to `blank` or marks them for OCR. [src: new]
- `extract(fileAt:)` has no classification mode input. Each mode calls the same function, so each mode gets the same result. [src: CLERK-002-R11]
- Put the decision of rules 1 to 3 in one named private function, such as `openReadable(_:)`. It decides if untrusted bytes go further. [src: CLERK-002-R19]
- The function reads the file only. It writes no file and changes no byte of the PDF. [src: docs/project/architecture.md]

## Data and examples

| Input file | Result |
| --- | --- |
| 3 pages: "Alpha invoice 2026", an empty page, "Gamma statement" | `.pages`: page 1 `embedded`, page 2 `none` with nil text, page 3 `embedded` |
| The bytes "This is not a PDF file." | `.unreadable` |
| An empty file | `.unreadable` |
| A path with no file | `.unreadable` |
| A PDF with a user password and an owner password | `.passwordProtected` |
| A PDF with only an owner password that blocks printing | `.pages`: page 1 `embedded`, text contains "Printing blocked" |

## Errors

- The function never throws. Each failure to open the file is the result `.unreadable`. [src: CLERK-002-R19]
- The function never runs OCR. CLERK-002-T03 adds OCR, and never runs it after `.unreadable`. [src: CLERK-002-R19]

## Controls

**Access:** None. The engine is the only caller. The function reads only the file at `url`, with the access that the caller already has.
**Input:** Each PDF is untrusted. Damaged, cut, empty, and random bytes give `.unreadable` or `.pages`, and never stop the process. No `try!`, `as!`, or force unwrap on a value from the file. [src: CLERK-002-R19, CLERK-002-S01]
**Output:** None. The function returns values to the engine and shows nothing.
**Data:** The page `text` is Personal. Do not log it, print it, or put it in an error. Do not try a password, and do not store one. [src: docs/features/CLERK-002-text-extraction/CLERK-002-FEATURE.md]
**Limits:** None in this task. CLERK-002-T03 adds the OCR page limit and the render size limit.

## Acceptance tests

**Test file:** `ClerkKit/Tests/ClerkTextTests/TextExtractorTests.swift`
**Run:** `swift test --package-path ClerkKit --filter TextExtractorTests`

The tests make each PDF at run time with Core Graphics and Core Text, in a new temporary folder for each test.

1. `textPdfGivesEmbeddedTextOfEachPage`
    - Kind: example
    - Automates: CLERK-002-Q01 (the text PDF)
    - Given: a 3-page PDF with the texts "Alpha invoice 2026", "", and "Gamma statement".
    - When: `extract(fileAt:)` runs 2 times on the file.
    - Then: the page numbers are `[1, 2, 3]`. The sources are `[embedded, none, embedded]`. Page 1 text contains "Alpha invoice 2026". Page 2 text is nil. Page 3 text contains "Gamma statement". The 2 results are equal.
2. `damagedFilesAreUnreadable`
    - Kind: example
    - Automates: CLERK-002-Q07 (the corrupted file)
    - Given: a file with the bytes "This is not a PDF file.", an empty file, and a path with no file.
    - When: `extract(fileAt:)` runs on each path.
    - Then: each result is `.unreadable`.
3. `lockedPdfIsPasswordProtected`
    - Kind: example
    - Automates: CLERK-002-Q07 (the protected PDF and the PDF that blocks printing)
    - Given: a PDF with a user password and an owner password. A PDF with only an owner password and printing not allowed, with the text "Printing blocked".
    - When: `extract(fileAt:)` runs on each file.
    - Then: the first result is `.passwordProtected`. The second result is `.pages` with 1 page, source `embedded`, and text that contains "Printing blocked".
4. `eachPdfGivesOneEntryPerPageAndBadBytesNeverCrash`
    - Kind: property
    - Automates: CLERK-002-S01 (generated damaged files)
    - Given: a seeded generator, seed `0xC1E72001`. Part 1: 40 PDFs with 1 to 12 pages, and about one empty page in 4. Part 2: 200 damaged files from a 2-page PDF: cut at a random length, 1 to 20 random bytes changed, or 0 to 4,096 random bytes.
    - When: `extract(fileAt:)` runs on each file.
    - Then: in part 1, each result is `.pages` with page numbers 1 to N in order. Each page with text is `embedded` and contains its text, for example "Marker 0 page 1". Each empty page is `none` with nil text. In part 2, the test process does not stop. No result is `.passwordProtected`. Each `.pages` result has 1 or more pages, numbered 1 to N.

## Keep working

- `ClerkKit/Tests/ClerkTextTests/TextSampleTests.swift`: all tests pass, with no change to the file.
- `ClerkKit/Tests/ClerkModelTests/ProfileNameTests.swift`: all tests pass, with no change to the file.
- `ClerkKit/Tests/ClerkStorageTests/SettingsStoreTests.swift`: all tests pass, with no change to the file.
- `TextSample.pages(count:firstPages:workable:)` keeps its signature.

## Not in this task

- The blank-page test and the broken-text test. Done in CLERK-002-T02.
- OCR, the OCR page limit, and the OCR render size limit. Done in CLERK-002-T03.
- The `text_ready` outcome with the page texts and the sample. Done in CLERK-002-T06.
- The check that the original bytes stay the same (CLERK-002-R09). Done in CLERK-002-T06.
- The full S01 run with 500 fuzzer files and the 100,000-point page. Done by the `security` agent.

## Questions

None.

## Work log

Add a row when a session ends before the task is done, and when an approach fails. The next session reads this log first, so that it does not try a failed approach again.

| Date | What was tried | Result | Next step |
| --- | --- | --- | --- |
