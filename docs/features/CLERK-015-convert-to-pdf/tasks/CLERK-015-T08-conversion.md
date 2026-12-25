# CLERK-015-T08: Conversion

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R04, CLERK-015-R05, CLERK-015-R06, CLERK-015-R09
**Files:** `ClerkKit/Sources/ClerkText/FileConversion.swift`
**Tests:** `FileConversionTests`

## Goal

`FileConversion.convert(_:kind:paper:into:)` writes the PDF of an image, a text document or a saved email.

## Current state

- `FileConversion.swift` has `ConversionError` (done) and the stub `convert` on the main actor. Keep the names, the signatures and the doc comments.
- Done in ClerkText: `ImagePDF.make(from:paper:) -> Data?`, `DocumentText.read(_:) -> NSAttributedString?`, `EmailMessage.read(_ data: Data) -> EmailMessage?`, `EmailText.attributed(_:) -> NSAttributedString`, `AttributedPDF.render(_:paper:margin:) -> Data?` (margin defaults to 72).

## Changes

1. Size: `let size = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0`; when `size > sizeLimit`, throw `ConversionError.tooLarge`.
2. The PDF data, by `kind`:
   - `.image`: `ImagePDF.make(from: file, paper: paper)`.
   - `.document`: `DocumentText.read(file)`, then `AttributedPDF.render(text, paper: paper)`.
   - `.email`: `Data(contentsOf: file)`, `EmailMessage.read`, `EmailText.attributed`, then `AttributedPDF.render`.
   When any step gives nil or throws, throw `ConversionError.unreadable`.
3. Write the data to `folder.appendingPathComponent(file.deletingPathExtension().lastPathComponent).appendingPathExtension("pdf")`; when writing fails, throw `ConversionError.unreadable`. Return that URL.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `FileConversionTests` tests pass, and no test that passed before fails.
