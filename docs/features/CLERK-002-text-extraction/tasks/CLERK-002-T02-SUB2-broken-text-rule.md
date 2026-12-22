# CLERK-002-T02-SUB2: Rule for broken embedded text

**Status:** Ready
**Parent:** [CLERK-002-T02](CLERK-002-T02-page-triage-and-ocr.md)
**Files:** `ClerkKit/Sources/ClerkText/BrokenTextCheck.swift`
**Tests:** `brokenTextLayerGetsOcrAndShortTextDoesNot`

## Goal

`BrokenTextCheck.isBroken(_:)` returns true when the embedded text of a page is not readable, such as a run of symbols in place of letters. The triage then sends that page to OCR.

## Current state

- `BrokenTextCheck.swift`: `enum BrokenTextCheck` (internal) with `static func isBroken(_ text: String) -> Bool`, a stub that returns `false`. Keep the name, signature, access level, and doc comments.
- `PageTriage` calls `isBroken` on each page with embedded text.

## Changes

1. Count the `Character`s of `text` that are not white space or newlines (`!character.isWhitespace`). Call this `total`.
2. Count those that are readable: `character.isLetter || character.isNumber || character.isPunctuation`. Call this `readable`.
3. Return `total > 0 && readable * 2 < total`: broken when fewer than half of the visible characters are readable.
4. Change the doc comment of the enum to: `/// Decides if the embedded text of a page is broken: fewer than half of its visible characters are letters, digits, or punctuation.`

## Examples

| Text | Result |
| --- | --- |
| `■◆●▲■◆●▲■◆` | true |
| `Hi` | false |
| `Total due 2026` | false |
| `   ` | false |
| `$1,204.55` | false |

## Done when

The test `brokenTextLayerGetsOcrAndShortTextDoesNot` passes, and no test that passed before fails.
