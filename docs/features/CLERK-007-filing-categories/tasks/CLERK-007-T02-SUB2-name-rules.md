# CLERK-007-T02-SUB2: Rules for a new category name

**Status:** Ready
**Parent:** [CLERK-007-T02](CLERK-007-T02-name-checks.md)
**Files:** `ClerkKit/Sources/ClerkModel/CategoryName.swift`
**Tests:** `unsafeAndLongNamesAreRefused`, `privateDataIsRefused`, `reservedNamesAreRefused`

## Goal

`problem(_:)` returns the first rule that a name breaks, or nil.

## Current state

`CategoryName.swift` has working `comparisonKey(_:)` and `check(_:in:)`. `check` calls `problem` on the trimmed name. `problem` is a stub that returns nil. Change only `problem`, and add `private` helpers.

## Changes

`problem(_ name: String) -> CategoryNameProblem?` checks these in order, and returns the first that applies:

1. `.empty`: `name.trimmingCharacters(in: .whitespacesAndNewlines)` is empty.
2. `.tooLong`: `name.count > maxLength`.
3. `.unsafe`: `name` starts with `.`, or contains `/` or `:`, or one of its `unicodeScalars` is in `CharacterSet.controlCharacters`.
4. `.privateData`: one of these `NSRegularExpression` patterns matches (case insensitive):
    - `\d(?:[ -]?\d){5,}` (6 or more digits, with at most one space or dash between digits)
    - `\p{Sc}\s?\d` (a currency sign before a digit)
    - `\d[\d,]*\.\d{2}\b` (a number with 2 decimals)
    - `\b\d+(?:[.,]\d+)?\s?(?:USD|EUR|GBP|CAD|AUD|JPY|CHF)\b` (a number before a currency code)
5. `.reserved`: `comparisonKey(name)` equals `comparisonKey` of one of `reservedNames`.

Make each regular expression one time, in a `private static let`. A pattern that does not compile is a programming error: use `try?` and treat nil as no match.

## Example

`"Acct 123-456-789"` gives `.privateData`. `"Form 1099"` gives nil. `"Needs Review"` gives `.reserved`.

## Done when

The tests `unsafeAndLongNamesAreRefused`, `privateDataIsRefused` and `reservedNamesAreRefused` pass, and no test that passed before fails.
