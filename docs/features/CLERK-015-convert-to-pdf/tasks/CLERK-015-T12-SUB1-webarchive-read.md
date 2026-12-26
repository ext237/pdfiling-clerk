# CLERK-015-T12-SUB1: Web archive reader

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R10
**Files:** `ClerkKit/Sources/ClerkText/WebArchive.swift`
**Tests:** `WebArchiveReadTests`

## Goal

`WebArchive.read(_:)` reads the saved page and its saved pictures from a Safari web archive.

## Current state

`WebArchive.swift` has the struct (done) and two stubs: `read` and `inlined`. Change only `read`. Keep every name, signature and doc comment. Add private helpers in the same file.

Done in ClerkText: `MIMEDecoding.string(_ data: Data, charset: String?) -> String` reads bytes in a character set name such as "UTF-8" or "ISO-8859-1", and uses UTF-8 when the name is nil or unknown. `InlinePicture(contentID:mimeType:data:)`.

## Changes

1. `guard let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any], let main = plist["WebMainResource"] as? [String: Any] else { return nil }`.
2. From `main`: `main["WebResourceMIMEType"] as? String` must be `"text/html"` (compare lowercased), else return nil. `guard let body = main["WebResourceData"] as? Data else { return nil }`. The html is `MIMEDecoding.string(body, charset: main["WebResourceTextEncodingName"] as? String)`. The page URL is `(main["WebResourceURL"] as? String).flatMap { URL(string: $0) }`.
3. Pictures: `let items = plist["WebSubresources"] as? [[String: Any]] ?? []`. For each item, in order: read `mime = (item["WebResourceMIMEType"] as? String ?? "").lowercased()`, `item["WebResourceData"] as? Data` and `item["WebResourceURL"] as? String`. When the mime starts with `"image/"` and both values are there, add `InlinePicture(contentID: url, mimeType: mime, data: bytes)`.
4. Return `WebArchive(html: html, pageURL: pageURL, pictures: pictures)`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `WebArchiveReadTests` tests pass, and no test that passed before fails.
