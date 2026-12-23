# CLERK-005-T05: Tag writer

**Status:** Ready
**Feature:** [CLERK-005](../CLERK-005-FEATURE.md)
**Covers:** CLERK-005-R11, CLERK-005-R12, CLERK-005-R13, CLERK-005-R14, CLERK-005-R15
**Files:** `ClerkKit/Sources/ClerkEngine/PDFTagWriter.swift`
**Tests:** `PDFTagWriterTests`

## Goal

`PDFTagWriter` writes merged keywords and the app data into a writable PDF, and leaves every other PDF as it was.

## Current state

- `PDFTagWriter.swift` has three stub functions. Keep the names, the signatures, and the doc comments. Add `private` helpers, each at most 40 lines.
- `PDFFacts.splitKeywords(_ value: Any?) -> [String]` splits a keywords attribute. `PDFFacts.appDataKey` is the attribute key. `ClerkAppData` is `Codable`.

## Changes

`merge(existing:tags:)`:

1. Start with `existing`. Keep a set of the lowercased keywords.
2. For each tag: trim whitespace; skip it when it is empty or its lowercased form is in the set; else append it and add it to the set.

`isProtected(_:)`:

1. True when `document.isLocked`, `document.isEncrypted`, or `!document.allowsDocumentChanges`.
2. True when a page (`document.page(at:)` for `0..<document.pageCount`) has an annotation with `widgetFieldType == .signature`.
3. Else false.

`write(tags:appData:to:)`:

1. `guard let document = PDFDocument(url: url), !isProtected(document) else { return false }`. Let `pages = document.pageCount`.
2. Copy `document.documentAttributes ?? [:]`. Set `PDFDocumentAttribute.keywordsAttribute` to `merge(existing: PDFFacts.splitKeywords(old keywords value), tags: tags).joined(separator: "; ")`. Set `PDFFacts.appDataKey` to the JSON of `appData` as a `String` (`JSONEncoder`; return false when it throws). Assign the attributes back.
3. Let `temporary = url.deletingLastPathComponent().appendingPathComponent(".clerk-tags-\(UUID().uuidString).pdf")`.
4. When `document.write(to: temporary)` is false, remove `temporary` with `try?` and return false.
5. When `PDFDocument(url: temporary)?.pageCount != pages`, remove `temporary` and return false.
6. `_ = try FileManager.default.replaceItemAt(url, withItemAt: temporary)` in a `do`/`catch`; on an error, remove `temporary` with `try?` and return false.
7. Return true.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `PDFTagWriterTests` pass, and no test that passed before fails.
