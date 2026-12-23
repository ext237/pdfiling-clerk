# CLERK-010-T01: Search terms

**Status:** Ready
**Feature:** [CLERK-010](../CLERK-010-FEATURE.md)
**Covers:** CLERK-010-R02
**Files:** `ClerkKit/Sources/ClerkIndex/SearchTerms.swift`
**Tests:** `SearchTermsTests`

## Goal

`SearchTerms` splits a query into folded words and phrases, and makes the FTS5 phrase of a term.

## Current state

- `SearchTerms.swift` has the enum `SearchTerms` with three functions that call `fatalError`. Keep the names, signatures and doc comments.

## Changes

1. `fold(_:)`: `text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).lowercased()`.
2. `parse(_:)`: walk the characters of `query` once. Keep a `current` string and an `inQuotes` flag.
   - A `"` ends the current term (if any), and flips `inQuotes`.
   - A whitespace character outside quotes ends the current term. Inside quotes it is added to `current`.
   - Any other character is added to `current`.
   - At the end, the current term ends too (an open quote counts as closed).
   - Ending a term: trim whitespace, and when it is not empty, append `fold(term)`. Then clear `current`.
3. `ftsPhrase(_:)`: `"\"" + term.replacingOccurrences(of: "\"", with: "\"\"") + "\"*"`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `SearchTermsTests` pass, and no test that passed before fails.
