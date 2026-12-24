# CLERK-008-T04: Local Rules matching

**Status:** Ready
**Feature:** [CLERK-008](../CLERK-008-FEATURE.md)
**Covers:** CLERK-008-R15, CLERK-008-R16, CLERK-008-R17, CLERK-008-R18
**Files:** `ClerkKit/Sources/ClerkEngine/RuleMatcher.swift`
**Tests:** `RuleMatcherTests`

## Goal

`RuleMatcher.match` checks the learned rules against the text of a PDF and gives the matching rule, no match, or a conflict. `RuleMatcher.result` turns a matched rule into a classification result.

## Current state

- `RuleMatcher.swift` has `RuleMatch` and `RuleMatcher` with two functions that return placeholder values. Replace their bodies. Keep the names, signatures and doc comments. Add `private static` helpers, each at most 40 lines.
- `SortingRule` (in `ClerkModel`): `id: UUID`, `issuer`, `documentType`, `matchTerms: [String]`, `categoryID: UUID`, `dateMethod: DateMethod` (`label: String?`, `precision`), `state: RuleState` (`.active`, `.off`, `.suspended`), `filedCount: Int`.
- `FilingCategory`: `id: UUID`, `name`, `removed: Bool`.
- `TextDates.date(using: DateMethod, in: String) -> String?` (in `ClerkText`) works and is tested.
- `ClassificationResult` has the init shown in the stub.
- Never write `!` after a value. Use `guard let x = ... else { ... }` or `if let`. `Int(text)` and `firstIndex(of:)` give optionals.

## Changes

1. `match`:
   - A rule counts only when `state == .active` and `categories` has a category with `id == rule.categoryID` and `removed == false`.
   - A counted rule matches when each of its `matchTerms` occurs in `text` (`text.range(of: term, options: [.caseInsensitive, .diacriticInsensitive]) != nil`) and `TextDates.date(using: rule.dateMethod, in: text)` is not nil. Keep each match with its date.
   - No match: `.noMatch`.
   - When two matches have a different `categoryID`, or a `documentType` that differs by `caseInsensitiveCompare`: `.conflict`.
   - Else the match with the most `matchTerms`; on a tie, the highest `filedCount`; on a tie, the first in `rules`. Return `.matched(rule, date: date)`.
2. `result(for:date:categoryName:)`: `documentDate: date`, `datePrecision: rule.dateMethod.precision`, `dateEvidence`: `The date after "<label>".` with a label, else `The first date in the text.`, `entity: rule.issuer`, `documentType: rule.documentType`, `category: categoryName`, `filingReason: "The sorting rule for <issuer> <documentType> matches."`, `tags: rule.matchTerms`, `providerAndModel: "local_rules:" + rule.id.uuidString`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `RuleMatcherTests` pass, and no test that passed before fails.
