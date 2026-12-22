# CLERK-004-T01-SUB3: Remove account numbers and money amounts from log reasons

**Status:** Ready
**Parent:** [CLERK-004-T01](CLERK-004-T01-log-writer.md)
**Files:** `ClerkKit/Sources/ClerkEngine/LogRedaction.swift`
**Tests:** `reasonsLoseDigitRunsAndAmounts`

## Goal

`LogRedaction.redact(_:)` replaces each money amount and each run of 6 or more digits with `[removed]`, so the log never holds an account number or a balance. Dates and short numbers stay.

## Current state

- `LogRedaction.swift`: `public enum LogRedaction` with `public static func redact(_ text: String) -> String`, a stub that returns `text`. Keep the name, signature, and doc comments.
- `FilingLog.append` already calls `redact` on each reason.

## Changes

Use `NSRegularExpression` (Foundation). Build each regex once, in `private static let` properties. Use `try?` with a fallback, never `try!`. Steps of `redact`, in this order:

1. **Money amounts** become `[removed]`. `NUMBER` is `(?:\d{1,3}(?:,\d{3})+|\d+)(?:\.\d+)?`: digits with optional `,` thousands groups, and an optional `.` followed by 1 or more digits. A `.` with no digit after it is not part of the number. `CODE` is `(?:` + `Locale.commonISOCurrencyCodes.joined(separator: "|")` + `)`. Replace each match of these 3 patterns:
    - Sign form: `[$€£¥] ?` + `NUMBER`.
    - Number then code: `(?<![\p{L}\d])` + `NUMBER` + ` ` + `CODE` + `(?![\p{L}\d])`.
    - Code then number: `(?<![\p{L}\d])` + `CODE` + ` ` + `NUMBER`.
2. **Digit runs**, keeping dates:
    1. A date is `(?<![\d-])\d{4}-\d{2}-\d{2}(?![\d-])`. Split the text from step 1 into date pieces and the text between them.
    2. In each piece that is not a date, replace each match of `\d(?:[ -]?\d){5,}` with `[removed]`: 6 or more digits, with at most one space or one dash between two digits.
    3. Join the pieces again in order. Dates are unchanged.
3. Return the result. Delete the line `// Stub of CLERK-004-T01, added by the task author. The developer replaces the body.`
4. Put each step in a `private static` helper. Keep each function body under 60 lines.

## Examples

| Input | Output |
| --- | --- |
| `Statement for account 12345678 with balance $1,250.00.` | `Statement for account [removed] with balance [removed].` |
| `Acct 1234 5678 9012 owes $1,204.55.` | `Acct [removed] owes [removed].` |
| `id 12345 end` | `id 12345 end` |
| `id 1-2-3-4-5-6 end` | `id [removed] end` |
| `paid 1204.55 USD today` | `paid [removed] today` |
| `paid EUR 99 today` | `paid [removed] today` |
| `paid $12.345 today` | `paid [removed] today` |
| `Due 2026-12-20 1234` | `Due 2026-12-20 1234` |
| `12 PDF pages, page 3 of 4` | unchanged |

## Done when

The test `reasonsLoseDigitRunsAndAmounts` passes, and no test that passed before fails.
