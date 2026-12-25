# CLERK-015-T06-SUB1: Email body decoding

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R06
**Files:** `ClerkKit/Sources/ClerkText/MIMEDecoding.swift`
**Tests:** `MIMEDecodingTests`

## Goal

`MIMEDecoding` decodes base64 and quoted-printable bodies, and reads bytes as text in a named character set.

## Current state

`MIMEDecoding.swift` has two stubs. Keep the names, the signatures and the doc comments. Add private helpers in the same file.

## Changes

1. `decode(_:transferEncoding:)`: switch on `transferEncoding?.lowercased().trimmingCharacters(in: .whitespaces)`.
   - `"base64"`: `Data(base64Encoded: body, options: .ignoreUnknownCharacters) ?? body`.
   - `"quoted-printable"`: work on the bytes (`[UInt8](body)`). First remove soft line breaks: `=` followed by `\r\n` or by `\n`. Then turn each `=` followed by two hexadecimal digits into the byte (`UInt8(hex, radix: 16)`); keep any other byte as it is. Return `Data(bytes)`.
   - Anything else: return `body`.
2. `string(_:charset:)`:
   - When `charset` is nil, use UTF-8. Otherwise `let cf = CFStringConvertIANACharSetNameToEncoding(charset as CFString)`; when `cf == kCFStringEncodingInvalidId`, use UTF-8; else `String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(cf))`.
   - Return `String(data: data, encoding: encoding) ?? String(data: data, encoding: .isoLatin1) ?? ""`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `MIMEDecodingTests` tests pass, and no test that passed before fails.
