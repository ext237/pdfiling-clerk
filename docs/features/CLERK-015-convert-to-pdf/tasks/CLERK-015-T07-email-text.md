# CLERK-015-T07: Email text

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R06, CLERK-015-R07
**Files:** `ClerkKit/Sources/ClerkText/EmailText.swift`
**Tests:** `EmailTextTests`

## Goal

`EmailText.attributed(_:)` lays out an email as styled text: header block, body with its inline pictures, attachments list.

## Current state

- `EmailText.swift` has a stub on the main actor. Keep the name, the signature, `@MainActor` and the doc comment.
- Done in ClerkText: `EmailMessage` (`from`, `to`, `cc`, `date`, `subject`, `html`, `text`, `pictures`, `attachments`), `InlinePicture` (`contentID`, `mimeType`, `data`), `HTMLCleaner.clean(_:)`.

## Changes

1. Start a `NSMutableAttributedString`. Fonts: `let bold = NSFont.boldSystemFont(ofSize: 12)`, `let plain = NSFont.systemFont(ofSize: 12)`.
2. Header lines, in order: ("From:", from), ("To:", to), ("Cc:", cc) only when cc is not empty, ("Date:", date), ("Subject:", subject). For each, append the label in `bold`, then `" " + value + "\n"` in `plain`. Then append `"\n"`.
3. Body:
   - When `html` is not nil: replace each `"cid:" + picture.contentID` with `"data:" + picture.mimeType + ";base64," + picture.data.base64EncodedString()`; clean it with `HTMLCleaner.clean`; read it with `try? NSAttributedString(data: Data(clean.utf8), options: [.documentType: NSAttributedString.DocumentType.html, .characterEncoding: String.Encoding.utf8.rawValue], documentAttributes: nil)` and append it when it is not nil.
   - Else when `text` is not nil: append it in `plain`.
4. When `attachments` is not empty: append `"\n"` in `plain` when the text does not end with a line break, then `"\n"`, then `"Attachments:"` in `bold`, then each name as `"\n" + name` in `plain`.
5. Return the string.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `EmailTextTests` tests pass, and no test that passed before fails.
