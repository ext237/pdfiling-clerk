# CLERK-015-T06-SUB2: Email headers

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R06
**Files:** `ClerkKit/Sources/ClerkText/MIMEHeaders.swift`
**Tests:** `MIMEHeadersTests`

## Goal

`MIMEHeaders` splits a header block into fields, finds a field and a parameter, and decodes encoded words.

## Current state

- `MIMEHeaders.swift` has `MIMEHeaderField` (done) and four stubs. Keep the names, the signatures and the doc comments. Add private helpers in the same file.
- `MIMEDecoding.decode(_:transferEncoding:)` and `MIMEDecoding.string(_:charset:)` in ClerkText are done.

## Changes

1. `parse`: split `block` on `"\n"` and drop a final `"\r"` from each line. A line that starts with a space or a tab is appended to the value of the last field, with one space between and its leading spaces and tabs removed. Any other line with a colon starts a field: the name is the text before the first colon, trimmed; the value is the text after it, trimmed. Lines with no colon are skipped.
2. `value`: the value of the first field whose name equals `name`, ignoring case (`caseInsensitiveCompare`).
3. `parameter`: split `value` on `;`; skip the first piece. For each other piece, split at the first `=`; when the trimmed left side equals `name` ignoring case, return the trimmed right side without surrounding double quotes.
4. `decodeWords`: use `NSRegularExpression` with the pattern `=\\?([^?]+)\\?([bBqQ])\\?([^?]*)\\?=`. Go through the matches in order and build the result:
   - Append the text between the previous match and this one, unless it is only spaces and tabs and there was a previous match (spaces between two encoded words are dropped).
   - Decode the word: for `B`/`b`, `Data(base64Encoded: text, options: .ignoreUnknownCharacters)`; for `Q`/`q`, replace `_` with a space, then `MIMEDecoding.decode(Data(text.utf8), transferEncoding: "quoted-printable")`. Then `MIMEDecoding.string(bytes, charset: charset)`.
   - After the last match, append the rest of the text.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `MIMEHeadersTests` tests pass, and no test that passed before fails.
