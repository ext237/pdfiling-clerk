# CLERK-008-T02: Learn a rule

**Status:** Ready
**Feature:** [CLERK-008](../CLERK-008-FEATURE.md)
**Covers:** CLERK-008-R01, CLERK-008-R02, CLERK-008-R03, CLERK-008-R04
**Files:** `ClerkKit/Sources/ClerkEngine/RuleProposal.swift`
**Tests:** `RuleProposalTests`

## Goal

`RuleProposal.make` turns a model result into a sorting rule. It keeps only match terms that occur in the text and hold no private value, and a date method that finds the same date again.

## Current state

- `RuleProposal.swift` has three functions that return empty values. Replace their bodies. Keep the names, signatures and doc comments. Add `private static` helpers, each at most 40 lines.
- `ClassificationResult` (in `ClerkModel`): `documentDate: String?` (`YYYY-MM-DD`, `YYYY-MM` or `YYYY`), `datePrecision: DatePrecision` (`.day`, `.month`, `.year`, `.none`), `dateEvidence: String?`, `entity: String?`, `documentType: String?`, `category: String`, `tags: [String]`.
- `FilingCategory`: `id: UUID`, `name`, `removed: Bool`.
- `SortingRule` (in `ClerkModel`) has an init `SortingRule(profileID:issuer:documentType:matchTerms:categoryID:dateMethod:updatedAt:)`; `state` is `.active` and `filedCount` 0 by default. `DateMethod(label: String?, precision: DatePrecision)`.
- `TextDates` (in `ClerkText`): `find(in:) -> [FoundDate]` (each with `range: Range<String.Index>`, `value`, `precision`) and `date(using: DateMethod, in: String) -> String?`. Both work and are tested.
- Never write `!` after a value. Use `guard let x = ... else { ... }` or `if let`. `Int(text)` and `firstIndex(of:)` give optionals.

## Changes

1. `isSafe(_ term:)`: false when `TextDates.find(in: term)` is not empty, or the term matches one of these regular expressions (Swift raw strings, `#"..."#`): `\d(?:[ -]?\d){5,}` (6 or more digits, spaces or dashes between), `[$€£]\s?\d` or `\d[\d,]*\.\d{2}\b` (money). Else true.
2. `dateMethod(of:text:)`:
   - `want` is `result.documentDate`. Nil when `want` is nil or `datePrecision` is `.none`.
   - `label`: in `result.dateEvidence` (trimmed), the first date of `TextDates.find(in: evidence)` whose `value`, cut to the length of `want` (`String(value.prefix(want.count))`), equals `want`. The label is the evidence text before that date: keep only the part after its last newline, then trim whitespace and the characters `:-–—,.()`. No date found, or a label that is empty, longer than 40 characters, or holds a digit, gives no label.
   - Try `DateMethod(label: label, precision: result.datePrecision)` first when there is a label, then `DateMethod(label: nil, precision: result.datePrecision)`. Return the first one where `TextDates.date(using: method, in: text) == want`. Else nil.
3. `make(from:text:categories:ownerID:now:)`, in this order; any failed step returns nil:
   - `entity` and `documentType` are not nil and not empty after trimming.
   - The category: the first of `categories` that is not `removed` and whose name equals `result.category` with `caseInsensitiveCompare`.
   - The terms: go through `[entity, documentType] + result.tags`. Trim each. Keep a term when it has 3 to 80 characters, `isSafe` is true, `text.range(of: term, options: [.caseInsensitive, .diacriticInsensitive]) != nil`, and no kept term is the same with `caseInsensitiveCompare`. Stop at 10 terms. The first kept term must be the entity, and at least 2 terms must be kept.
   - `dateMethod(of: result, text: text)` is not nil.
   - Return `SortingRule(profileID: ownerID, issuer: entity, documentType: documentType, matchTerms: terms, categoryID: category.id, dateMethod: method, updatedAt: now.timeIntervalSince1970)` with the trimmed entity and type.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `RuleProposalTests` pass, and no test that passed before fails.
