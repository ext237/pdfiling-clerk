# CLERK-015-T17-SUB2: Style escapes and image sets

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R07, R10
**Files:** `ClerkKit/Sources/ClerkText/HTMLCleaner.swift`
**Tests:** `HTMLCleanerRemoteStyleTests`, `HTMLCleanerStyleTests`, `HTMLCleanerTests`

## Goal

A style cannot load an outside picture by writing `url` with escapes (`u\72 l(...)`) or by naming it in an image set (`image-set("https://..." 1x)`).

## Current state

`cleanStyle(_:)` in `HTMLCleaner.swift` removes each `@import` rule, then puts `none` in place of each `url(...)` that is not `data:`.

## Changes

1. Add `private static func decodeEscapes(_ css: String) -> String` with the doc comment "`css` with each escape written out: a backslash and 1 to 6 hex digits, with one space, tab or line break after them, is that character; a backslash and any other character is that character." Use this shape:

   ```swift
   var result = ""
   var rest = Substring(css)
   while let slash = rest.firstIndex(of: "\\") {
       result += rest[..<slash]
       rest = rest[rest.index(after: slash)...]
       let digits = rest.prefix(6).prefix { $0.isHexDigit }
       if !digits.isEmpty {
           if let code = UInt32(digits, radix: 16), let scalar = Unicode.Scalar(code) {
               result.unicodeScalars.append(scalar)
           }
           rest = rest.dropFirst(digits.count)
           if let next = rest.first, next == " " || next == "\t" || next == "\n" {
               rest = rest.dropFirst()
           }
       } else if let next = rest.first {
           result.append(next)
           rest = rest.dropFirst()
       }
   }
   return result + rest
   ```

2. In `cleanStyle`, first set the text to `decodeEscapes(css)`, then do the `@import` and `url(...)` steps as now.
3. Then put `none` in place of each image set, with `NSRegularExpression`, case-insensitive, pattern `(?:-webkit-)?image-set\([^()]*(?:\([^()]*\)[^()]*)*\)`.
4. Update the doc comments of `cleanStyle` and `cleanStyles(in:)` to say that escapes are written out and image sets are removed.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `HTMLCleanerRemoteStyleTests`, `HTMLCleanerStyleTests` and `HTMLCleanerTests` tests pass, and no test that passed before fails.
