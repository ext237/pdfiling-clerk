# CLERK-015-T05: Document reader

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R05, CLERK-015-R07
**Files:** `ClerkKit/Sources/ClerkText/DocumentText.swift`
**Tests:** `DocumentTextTests`

## Goal

`DocumentText.read(_:)` reads a Word, RTF, OpenDocument, plain text or HTML file as styled text.

## Current state

- `DocumentText.swift` has a stub on the main actor. Keep the name, the signature, `@MainActor` and the doc comment.
- `HTMLCleaner.clean(_:)` in ClerkText is done.

## Changes

Switch on `url.pathExtension.lowercased()`:

- `"txt"`: read `let data = try? Data(contentsOf: url)`. The text is `String(data: data, encoding: .utf8)`, or else `NSString(contentsOf: url, usedEncoding: &used)` as String (with `var used: UInt = 0`), or else `String(data: data, encoding: .isoLatin1)`. Return `NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: 12)])`.
- `"html"`, `"htm"`: read the file as text the same way, clean it with `HTMLCleaner.clean`, then `try? NSAttributedString(data: Data(clean.utf8), options: [.documentType: NSAttributedString.DocumentType.html, .characterEncoding: String.Encoding.utf8.rawValue], documentAttributes: nil)`.
- `"docx"`: `try? NSAttributedString(url: url, options: [.documentType: NSAttributedString.DocumentType.officeOpenXML], documentAttributes: nil)`.
- `"doc"`: the same with `.docFormat`. `"rtf"`: `.rtf`. `"odt"`: `.openDocument`.
- Any other extension: nil.

Return nil when reading fails.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `DocumentTextTests` tests pass, and no test that passed before fails.
