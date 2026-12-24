# CLERK-008-T01: Dates in text

**Status:** Split
**Subtasks:** [SUB1](CLERK-008-T01-SUB1-number-dates.md), [SUB2](CLERK-008-T01-SUB2-named-dates.md), [SUB3](CLERK-008-T01-SUB3-find-and-method.md)
**Feature:** [CLERK-008](../CLERK-008-FEATURE.md)
**Covers:** CLERK-008-R02, CLERK-008-R15
**Files:** `ClerkKit/Sources/ClerkText/TextDates.swift`
**Tests:** `TextDatesTests`

## Goal

`TextDates.find` finds the dates in a text with no model. `TextDates.date(using:in:)` gives the date that a rule's date method finds.

## Current state

- `TextDates.swift` has `FoundDate` and `TextDates` with two functions that return empty values. Replace their bodies. Keep the names, signatures and doc comments. Add `private static` helpers, each at most 40 lines.
- `DateMethod` (in `ClerkModel`) has `label: String?` and `precision: DatePrecision`. `DatePrecision` has `.day`, `.month`, `.year`, `.none`.

## Changes

1. `find(in:)`: run these six patterns with `NSRegularExpression` and the option `.caseInsensitive`. `MONTH` stands for `january|february|march|april|may|june|july|august|september|october|november|december|jan|feb|mar|apr|jun|jul|aug|sept|sep|oct|nov|dec` (keep this order: long names first).
   Write each pattern as a Swift raw string, `#"..."#`, exactly as shown:
   1. `\b(\d{4})-(\d{1,2})-(\d{1,2})\b`: groups year, month, day. Precision day.
   2. `\b(\d{1,2})[/.-](\d{1,2})[/.-](\d{4}|\d{2})\b`: groups month, day, year. Precision day.
   3. `\b(MONTH)\.?\s+(\d{1,2})(?:st|nd|rd|th)?,?\s+(\d{4})\b`: groups month name, day, year. Precision day.
   4. `\b(\d{1,2})(?:st|nd|rd|th)?\s+(MONTH)\.?,?\s+(\d{4})\b`: groups day, month name, year. Precision day.
   5. `\b(MONTH)\.?,?\s+(\d{4})\b`: groups month name, year. Precision month.
   6. `\b(\d{1,2})/(\d{4})\b`: groups month, year. Precision month.
   - Pattern 2: when the first number is above 12 and the second is 12 or less, the first is the day and the second the month. A 2-digit year `yy` is `2000 + yy`.
   - A month name gives its number by its first 3 letters (`jan` 1 ... `dec` 12; `sept` and `sep` are 9).
   - Drop a match unless: the year is 1900 to 2100, the month 1 to 12, and the day 1 to the number of days of that month (February has 29 days in a leap year: divisible by 4 and not by 100, or divisible by 400).
   - `value`: `String(format: "%04d-%02d-%02d", year, month, day)` for day precision, `String(format: "%04d-%02d", year, month)` for month precision.
   - `range`: `Range(match.range, in: text)`.
   - Overlaps: put all kept matches of all patterns in one list, sort by `range.lowerBound`, and for equal starts the longer match first. Walk the list and keep a match only when it starts at or after the end of the last kept match.
2. `date(using:in:)`:
   - A date is good enough when its precision is `.day`, or when it is `.month` and `method.precision` is `.month` or `.year`.
   - The result is the date's `value` cut to the method's precision: the first 10 characters for `.day`, 7 for `.month`, 4 for `.year`. `method.precision == .none` gives nil.
   - With `label == nil`: the first good enough date of `find(in: text)`.
   - With a label: for each place where `text` contains the label (`text.range(of: label, options: [.caseInsensitive, .diacriticInsensitive], range: ...)`, from the start, then after each place found), take the first good enough date whose `range.lowerBound` is at or after the end of the label and at most 40 characters after it (`text.distance(from: labelEnd, to: date.range.lowerBound) <= 40`). The first such date wins. No date at any place gives nil.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `TextDatesTests` pass, and no test that passed before fails.
