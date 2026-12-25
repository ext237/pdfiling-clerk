# CLERK-015-T06-SUB4: Email message

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R06
**Files:** `ClerkKit/Sources/ClerkText/EmailMessage.swift`
**Tests:** `EmailMessageTests`

## Goal

`EmailMessage.read(_:)` reads a saved email: its headers, its HTML and text bodies, its inline pictures and the names of its attachments.

## Current state

- `EmailMessage.swift` has the struct (done) and the stub `read`. Keep the names, the signatures and the doc comments. Add private helpers in the same file.
- Done in ClerkText: `MIMEPart.parse(_:)` (a tree: `headers`, `body` decoded, `parts`, `contentType`), `MIMEHeaders.value(_:in:)`, `MIMEHeaders.parameter(_:in:)`, `MIMEHeaders.decodeWords(_:)`, `MIMEDecoding.string(_:charset:)`, and `InlinePicture`.

## Changes

1. `let root = MIMEPart.parse(data)`. Return nil when `MIMEHeaders.value("From", in: root.headers)` and `MIMEHeaders.value("Subject", in: root.headers)` are both nil.
2. Headers: `from`, `to`, `cc`, `subject` are `MIMEHeaders.decodeWords(value)`, or `""` when missing. `date` is the value as it is, or `""`.
3. Collect the leaf parts (parts with no children) of the tree, depth first, in order. For each leaf:
   - Let `disposition = MIMEHeaders.value("Content-Disposition", in: leaf.headers) ?? ""`, `typeValue = MIMEHeaders.value("Content-Type", in: leaf.headers) ?? ""`, `contentID = MIMEHeaders.value("Content-ID", in: leaf.headers)` with `<` and `>` removed and trimmed.
   - The file name: `MIMEHeaders.parameter("filename", in: disposition) ?? MIMEHeaders.parameter("name", in: typeValue)`, decoded with `decodeWords`.
   - It is an attachment when `disposition` starts with `attachment` (ignoring case), or when it has a file name and no Content-ID. Add the file name, or `"Unnamed attachment"`, to `attachments`.
   - Else, when `leaf.contentType` starts with `image/` and it has a Content-ID: add `InlinePicture(contentID:mimeType: leaf.contentType, data: leaf.body)`.
   - Else, `text/html` and `html` still nil: `html = MIMEDecoding.string(leaf.body, charset: MIMEHeaders.parameter("charset", in: typeValue))`. `text/plain` and `text` still nil: the same for `text`.
4. Return the message.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `EmailMessageTests` tests pass, and no test that passed before fails.
