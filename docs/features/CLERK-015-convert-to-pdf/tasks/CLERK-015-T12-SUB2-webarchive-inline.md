# CLERK-015-T12-SUB2: Web archive pictures

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R10
**Files:** `ClerkKit/Sources/ClerkText/WebArchive.swift`
**Tests:** `WebArchiveInlineTests`, `PackageDocumentTests`

## Goal

`WebArchive.inlined(_:)` puts each saved picture into the page as a `data:` address.

## Current state

`WebArchive.swift` has the struct, `read` (done) and the stub `inlined`. Change only `inlined`. Keep every name, signature and doc comment. Add private helpers in the same file.

## Changes

1. Parse: `guard let document = try? XMLDocument(data: Data(archive.html.utf8), options: [.documentTidyHTML]), let root = document.rootElement() else { return archive.html }`. Keep `document` in a variable until the end of the function.
2. Look-up table: `var saved: [String: InlinePicture] = [:]`; for each picture, `saved[picture.contentID] = picture`.
3. For each `XMLElement` of `((try? root.nodes(forXPath: ".//img")) ?? []).compactMap { $0 as? XMLElement }` (search with `.//`, never `//`):
   - `guard let source = element.attribute(forName: "src")?.stringValue` else skip it.
   - The full address: `URL(string: source, relativeTo: archive.pageURL)?.absoluteString`. Look up `saved[full]`, or else `saved[source]`.
   - When a picture is found, set the attribute: `element.attribute(forName: "src")?.stringValue = "data:\(picture.mimeType);base64,\(picture.data.base64EncodedString())"`, with real string interpolation (one backslash).
4. Return `root.xmlString`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `WebArchiveInlineTests` and `PackageDocumentTests` tests pass, and no test that passed before fails.
