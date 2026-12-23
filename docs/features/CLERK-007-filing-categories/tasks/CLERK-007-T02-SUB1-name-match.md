# CLERK-007-T02-SUB1: Match a name with the existing categories

**Status:** Ready
**Parent:** [CLERK-007-T02](CLERK-007-T02-name-checks.md)
**Files:** `ClerkKit/Sources/ClerkModel/CategoryName.swift`
**Tests:** `matchIgnoresCaseSpacingPluralsAndFillerWords`, `uncheckedOrRemovedMatchIsNotAllowed`

## Goal

`comparisonKey(_:)` and `check(_:in:)` work. `problem(_:)` stays a stub that returns nil (SUB2 builds it).

## Current state

`CategoryName.swift` has `CategoryNameProblem`, `CategoryNameCheck`, and `CategoryName` with `maxLength`, `reservedNames`, `fillerWords`, and stubs `comparisonKey`, `problem` and `check`. `FilingCategory` (same module) has `name: String`, `checked: Bool` and `removed: Bool`. Keep the names and the doc comments.

## Changes

1. `comparisonKey(_ name: String) -> String`:
    1. Lowercase `name`.
    2. Split it into words at each space, `-` and `_`. Drop empty words.
    3. Drop each word that is in `fillerWords`.
    4. Remove one final `s` from each word.
    5. Join the words with no separator, and return the result.
2. `check(_ name: String, in categories: [FilingCategory]) -> CategoryNameCheck`:
    1. `let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)`. When it is empty, return `.refused(.empty)`.
    2. `let key = comparisonKey(trimmed)`. When `key` is not empty, find the categories with the same key:
        - When one of them has `checked == true` and `removed == false`, return `.existing(that category)`.
        - Else, when there is one, return `.notAllowed(the first one)`.
    3. When `problem(trimmed)` is not nil, return `.refused(problem)`.
    4. Return `.new(trimmed)`.

## Example

`comparisonKey("Bank-Documents")` and `comparisonKey("banks")` are both `"bank"`. `comparisonKey("Credit Cards")` is `"creditcard"`.

## Done when

The tests `matchIgnoresCaseSpacingPluralsAndFillerWords` and `uncheckedOrRemovedMatchIsNotAllowed` pass, and no test that passed before fails.
