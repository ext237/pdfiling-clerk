# CLERK-002-T06: Result and data safety

**Status:** Ready
**Feature:** [CLERK-002](../CLERK-002-FEATURE.md)
**Covers:** CLERK-002-R08, CLERK-002-R09, CLERK-002-R10, CLERK-002-R25, CLERK-002-S02
**Files:** `ClerkKit/Sources/ClerkText/TextPreparation.swift`
**Tests:** `textReadyHoldsPageTextsAndSample`, `otherOutcomesPassThrough`, `originalBytesAndFolderStayTheSame`

## Goal

`TextPreparation.prepare(fileAt:ocrPageLimit:firstPages:)` runs the page triage of one PDF and returns `textReady` with the page texts and the text sample, or the triage outcome. It never writes a file and never changes the PDF.

## Current state

- `PageTriage` (same module, `PageTriage.swift`) has `init(recognizer:)` and `func triage(fileAt url: URL, ocrPageLimit: Int) async -> PageTriageResult`. `PageTriageResult` has the cases `pages([PageText])`, `unreadable`, `passwordProtected` and `tooManyOcrPages`.
- `TextSample.pages(count: Int, firstPages: Int, workable: Bool) -> [Int]` (same module) returns 1-based page numbers.
- `PageText` has `pageNumber: Int` (1-based), `text: String?` and `textSource: TextSource`, and is `Equatable` and `Sendable`.
- `TextPreparation.swift` holds the public types below, and `prepare` is a stub that returns `.unreadable`. Keep the names and the doc comments.

## Changes

1. `public enum TextPreparationResult: Equatable, Sendable` with these cases, each with a `///` doc comment:
    - `textReady(pages: [PageText], sample: [PageText])`: every page in page order, and the sample pages in sample order.
    - `unreadable`, `passwordProtected`, `tooManyOcrPages`: the triage outcome of the same name.
2. `public struct TextPreparation: Sendable`:
    - `public let triage: PageTriage`
    - `public init(triage: PageTriage = PageTriage())`
    - `public func prepare(fileAt url: URL, ocrPageLimit: Int, firstPages: Int) async -> TextPreparationResult`:
        1. `let result = await triage.triage(fileAt: url, ocrPageLimit: ocrPageLimit)`.
        2. Map `unreadable`, `passwordProtected` and `tooManyOcrPages` to the case of the same name.
        3. For `pages(let pages)`: `let numbers = TextSample.pages(count: pages.count, firstPages: firstPages, workable: true)`. The sample is `numbers.compactMap { number in pages.first { $0.pageNumber == number } }`. Return `.textReady(pages: pages, sample: sample)`.
3. The doc comment of `TextPreparation` says: it writes no file, it never changes the PDF, and the page text goes only to the caller. Name CLERK-002-R08, R09, R10, R25.

`workable` is always `true` in milestone 1. The workable check and `insufficient_text` come with CLERK-002-T05 in milestone 2.

## Example

A 4-page text PDF with `firstPages: 1` gives `textReady` with pages 1, 2, 3, 4, and the sample pages 1 and 4.

## Done when

The three tests in `TextPreparationTests` pass, and no test that passed before fails.
