# CLERK-008-T01-SUB2: Dates with month names

**Status:** Ready
**Parent:** [CLERK-008-T01](CLERK-008-T01-text-dates.md)
**Files:** `ClerkKit/Sources/ClerkText/TextDates.swift`
**Tests:** `namedDatesAreFound`, `namedDatesKeepOverlaps`

## Goal

`namedDates` finds the dates written with a month name.

## Current state

- `TextDates.swift` has `FoundDate`, and `TextDates` with `monthNames`, a working `matches(_:in:)` helper, and six functions that return empty values. Keep the names, signatures and doc comments. Do not change `matches`. Add `private static` helpers if needed, each at most 40 lines.
- `matches(pattern, in: text)` gives each match of a case-insensitive regular expression as `(range: Range<String.Index>, groups: [String])`; a group that did not take part is `""`.
- `FoundDate(range:value:precision:)`; `DatePrecision` has `.day`, `.month`, `.year`, `.none`.
- Write each pattern as a Swift raw string, `#"..."#`, exactly as shown. In a raw string, `\#(monthNames)` puts the month names in the pattern.
- Convert a group with `Int(group)`; skip the match when it gives nil.
- `value(year:month:day:)` and `monthNumber(_:)` work and are tested: use them.
- Never write `!` after a value. Use `guard let x = ... else { ... }` or `if let`. `Int(text)` and `firstIndex(of:)` give optionals.

## Changes

Replace only `namedDates`. The results of three patterns, appended in this order; skip a match when `monthNumber` or `value` gives nil, and keep overlapping matches:

1. `#"\b(\#(monthNames))\.?\s+(\d{1,2})(?:st|nd|rd|th)?,?\s+(\d{4})\b"#`: groups month name, day, year. Precision `.day`.
2. `#"\b(\d{1,2})(?:st|nd|rd|th)?\s+(\#(monthNames))\.?,?\s+(\d{4})\b"#`: groups day, month name, year. Precision `.day`.
3. `#"\b(\#(monthNames))\.?,?\s+(\d{4})\b"#`: groups month name, year. `value(year:month:day: nil)`, precision `.month`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests `namedDatesAreFound` and `namedDatesKeepOverlaps` pass, and no test that passed before fails.
