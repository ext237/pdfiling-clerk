# CLERK-008-T01-SUB3: Find dates and use a date method

**Status:** Ready
**Parent:** [CLERK-008-T01](CLERK-008-T01-text-dates.md)
**Files:** `ClerkKit/Sources/ClerkText/TextDates.swift`
**Tests:** `TextDatesTests`

## Goal

`find` gives the dates of a text in order with no overlap. `date(using:in:)` gives the date that a rule's date method finds.

## Current state

- `TextDates.swift`: `numberDates(in:)` and `namedDates(in:)` work and are tested; each gives its dates in no set order, with overlaps. `find` and `date(using:in:)` return empty values. Replace only these two. Add `private static` helpers if needed, each at most 40 lines.
- `DateMethod` (in `ClerkModel`) has `label: String?` and `precision: DatePrecision`.
- Never write `!` after a value. Use `guard let x = ... else { ... }` or `if let`. `Int(text)` and `firstIndex(of:)` give optionals.

## Changes

1. `find(in:)`:
   ```swift
   let all = (numberDates(in: text) + namedDates(in: text)).sorted { first, second in
       if first.range.lowerBound != second.range.lowerBound {
           return first.range.lowerBound < second.range.lowerBound
       }
       return first.range.upperBound > second.range.upperBound
   }
   var kept: [FoundDate] = []
   for date in all where kept.last.map({ date.range.lowerBound >= $0.range.upperBound }) ?? true {
       kept.append(date)
   }
   return kept
   ```
2. `date(using:in:)`:
   - Nil when `method.precision == .none`.
   - A date is good enough when `date.precision == .day`, or when `date.precision == .month` and `method.precision != .day`.
   - The result is `String(date.value.prefix(length))`, with `length` 10 for `.day`, 7 for `.month`, 4 for `.year`.
   - `let dates = find(in: text)`.
   - With `method.label == nil`: the first good enough date of `dates`.
   - With a label: start with `var searchStart = text.startIndex`. Loop: `guard let found = text.range(of: label, options: [.caseInsensitive, .diacriticInsensitive], range: searchStart..<text.endIndex) else { return nil }`. Take the first good enough date of `dates` with `date.range.lowerBound >= found.upperBound` and `text.distance(from: found.upperBound, to: date.range.lowerBound) <= 40`; when there is one, return its result. Else set `searchStart = found.upperBound` and loop again.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `TextDatesTests` pass, and no test that passed before fails.
