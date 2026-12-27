# CLERK-014-T08: Strict text check

**Status:** Ready
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R09
**Files:** `ClerkKit/Sources/ClerkEngine/PDFShrink.swift`
**Tests:** `ShrinkTextCheckTests`, `PDFShrinkTests`, `FilingShrinkTests`

## Goal

A changed PDF replaces the original only when each page keeps all of its embedded text. Spaces and line breaks may change; letters, digits and marks may not be lost.

## Current state

In `PDFShrink.swift`, `pageTexts(_:)` gives the length of the trimmed text of each page, and `checks(_:pageCount:texts:)` passes a page when its new length is at least 9/10 of the old one (`new >= old * 9 / 10`). Both are `public static`; keep their names and signatures.

## Changes

1. `pageTexts`: for each page, count the characters of `document.page(at: index)?.string ?? ""` that are not white space or line breaks (`!$0.isWhitespace && !$0.isNewline`). Doc comment: "The number of characters on each page that are not spaces or line breaks."
2. `checks`: a page passes when its new count is at least the old count (`new >= old`). Keep the page-count check. Doc comment: "CLERK-014-R09: the new file opens, has the same page count, and keeps every character of the embedded text of each page; only spaces and line breaks may differ."

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `ShrinkTextCheckTests`, `PDFShrinkTests` and `FilingShrinkTests` tests pass, and no test that passed before fails.
