# CLERK-015-T06-SUB3: Email parts

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R06
**Files:** `ClerkKit/Sources/ClerkText/MIMEPart.swift`
**Tests:** `MIMEPartTests`

## Goal

`MIMEPart.parse(_:)` reads an email into a tree of parts, and `contentType` gives the type of a part.

## Current state

- `MIMEPart.swift` has the struct (done) and two stubs: `contentType` and `parse`. Keep the names, the signatures and the doc comments. Add private helpers in the same file.
- Done in ClerkText: `MIMEHeaders.parse`, `MIMEHeaders.value`, `MIMEHeaders.parameter`, `MIMEDecoding.decode`.

## Changes

1. `contentType`: `MIMEHeaders.value("Content-Type", in: headers)`, the text before the first `;`, trimmed and lowercased. When there is none or it is empty: `"text/plain"`.
2. `parse`: work on the bytes as ISO Latin 1 text so every byte maps to one character and back: `let text = String(data: data, encoding: .isoLatin1) ?? ""`. Turn each piece of text back into bytes with `piece.data(using: .isoLatin1) ?? Data()`.
   - Find the end of the header block: the first `"\r\n\r\n"` or `"\n\n"`, whichever comes first. With none, the whole text is the header block and the body is empty.
   - `headers = MIMEHeaders.parse(headerText)`.
   - When the type starts with `multipart/` and `MIMEHeaders.parameter("boundary", in: typeValue)` gives a boundary: split the body into lines (keep the line endings), and collect pieces between lines whose text, with the line ending removed, is `"--" + boundary`; stop at a line that is `"--" + boundary + "--"`. Skip the text before the first boundary. Remove the line ending at the end of each piece (the one just before the next boundary line). Each piece becomes `MIMEPart.parse(pieceBytes)`. Return `MIMEPart(headers: headers, body: Data(), parts: children)`.
   - Otherwise: `body = MIMEDecoding.decode(bodyBytes, transferEncoding: MIMEHeaders.value("Content-Transfer-Encoding", in: headers))`, and return a part with no children.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `MIMEPartTests` tests pass, and no test that passed before fails.
