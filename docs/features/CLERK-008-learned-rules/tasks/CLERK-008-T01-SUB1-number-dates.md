# CLERK-008-T01-SUB1: Real dates and number dates

**Status:** Ready
**Parent:** [CLERK-008-T01](CLERK-008-T01-text-dates.md)
**Files:** `ClerkKit/Sources/ClerkText/TextDates.swift`
**Tests:** `valuesAreRealDates`, `monthNamesGiveNumbers`, `numberDatesAreFound`, `numberDatesKeepOverlaps`

## Goal

`value` checks a date and writes it, `monthNumber` reads a month name, and `numberDates` finds the dates written with numbers.

## Current state

- `TextDates.swift` has `FoundDate`, and `TextDates` with `monthNames`, a working `matches(_:in:)` helper, and six functions that return empty values. Keep the names, signatures and doc comments. Do not change `matches`. Add `private static` helpers if needed, each at most 40 lines.
- `matches(pattern, in: text)` gives each match of a case-insensitive regular expression as `(range: Range<String.Index>, groups: [String])`; a group that did not take part is `""`.
- `FoundDate(range:value:precision:)`; `DatePrecision` has `.day`, `.month`, `.year`, `.none`.
- Write each pattern as a Swift raw string, `#"..."#`, exactly as shown. In a raw string, `\#(monthNames)` puts the month names in the pattern.
- Convert a group with `Int(group)`; skip the match when it gives nil.

## Changes

Replace only `value`, `monthNumber` and `numberDates`.

1. `value(year:month:day:)`: nil unless `1900...2100 ~= year` and `1...12 ~= month`. With `day == nil`: `String(format: "%04d-%02d", year, month)`. Else nil unless `1...days ~= day`, where `days` is 31 for months 1, 3, 5, 7, 8, 10, 12; 30 for 4, 6, 9, 11; for 2: 29 when `(year % 4 == 0 && year % 100 != 0) || year % 400 == 0`, else 28. Then `String(format: "%04d-%02d-%02d", year, month, day)`.
2. `monthNumber(_:)`: nil when the name has fewer than 3 letters. Else the first 3 letters, lowercased, looked up in `["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]`; the month is the index + 1. Also nil when the lowercased name is not one of the words of `monthNames` (split on `|`), so `Date` gives nil.
3. `numberDates(in:)`: the results of three patterns, appended in this order:
   - `#"\b(\d{4})-(\d{1,2})-(\d{1,2})\b"#`: groups year, month, day. `value(year:month:day:)`, precision `.day`.
   - `#"\b(\d{1,2})[/.-](\d{1,2})[/.-](\d{4}|\d{2})\b"#`: groups first, second, year. When `first > 12` and `second <= 12`, the day is `first` and the month `second`; else the month is `first` and the day `second`. A year of 2 characters is `2000 + year`. Precision `.day`.
   - `#"\b(\d{1,2})/(\d{4})\b"#`: groups month, year. `value(year:month:day: nil)`, precision `.month`.
   - Skip each match where `value` gives nil. Keep overlapping matches: do not remove any.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests `valuesAreRealDates`, `monthNamesGiveNumbers`, `numberDatesAreFound` and `numberDatesKeepOverlaps` pass, and no test that passed before fails.
