# CLERK-003-T02-SUB5: Check the date

**Status:** Ready
**Parent:** [CLERK-003-T02](CLERK-003-T02-request-and-result-validation.md)
**Files:** `ClerkKit/Sources/ClerkClassify/ResultValidation.swift`
**Tests:** `datesFollowTheirPrecision`

## Goal

Build `private static func checkDate(_ result: ClassificationResult, filingDate: Date, timeZone: TimeZone) -> String?`. Change nothing else in the file.

## Current state

`validate` and `cleanTexts` work. `cleanTexts` already trimmed `dateEvidence`, and made an empty one nil. `checkDate` is a stub that returns nil. `result.documentDate` is `String?`, and `result.datePrecision` is `DatePrecision` (`.day`, `.month`, `.year`, `.none`).

## Changes

1. `let date = result.documentDate?.trimmingCharacters(in: .whitespacesAndNewlines)`. Treat an empty `date` as nil.
2. When `result.datePrecision == .none`: return `"document_date"` when `date` is not nil, else return nil.
3. When `result.dateEvidence == nil`, return `"date_evidence"`.
4. When `date` is nil, return `"document_date"`.
5. Split `date` at `-` into parts. Every part must be all ASCII digits (`part.allSatisfy { $0.isASCII && $0.isNumber }`). The part counts and lengths must be: `.year` one part of 4; `.month` 4 and 2; `.day` 4, 2 and 2. Otherwise return `"document_date"`.
6. Convert the parts with `Int(...)`. A month must be 1 to 12. Otherwise return `"document_date"`.
7. For `.day`: make `var calendar = Calendar(identifier: .gregorian)` with `calendar.timeZone = timeZone`. `let components = DateComponents(year: y, month: m, day: d)`. When `components.isValidDate(in: calendar)` is false, return `"document_date"`. (Do not use `calendar.date(from:)` for this check: it turns February 30 into March 2.)
8. Not later than the filing day: make a `DateFormatter` with `calendar`, `locale = Locale(identifier: "en_US_POSIX")`, `timeZone = timeZone`, and `dateFormat = "yyyy-MM-dd"`. `let today = formatter.string(from: filingDate)`. When `date > String(today.prefix(date.count))`, return `"document_date"`.
9. Return nil.

## Example

On 2026-12-22: `"2026-12"` with `.month` gives nil. `"2026-02-30"` with `.day` gives `"document_date"`. `"2027"` with `.year` gives `"document_date"`.

## Done when

The test `datesFollowTheirPrecision` passes, and no test that passed before fails.
