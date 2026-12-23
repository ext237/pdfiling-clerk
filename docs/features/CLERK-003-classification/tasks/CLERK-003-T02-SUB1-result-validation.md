# CLERK-003-T02-SUB1: Result validation

**Status:** Replaced by SUB4, SUB5. The coder wrote one 148-line function; two tests failed.
**Parent:** [CLERK-003-T02](CLERK-003-T02-request-and-result-validation.md)
**Files:** `ClerkKit/Sources/ClerkClassify/ResultValidation.swift`
**Tests:** `validResultIsCleanedAndUsesStoredCategory`, `datesFollowTheirPrecision`, `fieldLimitsAndPathsAreRefused`

## Goal

`ResultValidation.validate(_:categories:filingDate:timeZone:)` returns `.valid` with a cleaned result, or `.invalid(reason:)`.

## Current state

- `ResultValidation.swift` has `ResultCheck` and a stub `validate`. Keep the names, the signatures and the doc comments. Add `private static` helpers.
- `ClassificationResult` and `DatePrecision` (module `ClerkModel`) are in `ClassificationResult.swift`.
- `CategoryName.check(_ name: String, in: [FilingCategory]) -> CategoryNameCheck` (module `ClerkModel`) gives `.existing(FilingCategory)`, `.notAllowed(FilingCategory)`, `.new(String)` or `.refused(CategoryNameProblem)`.

## Changes

1. Clean each text field: `trimmingCharacters(in: .whitespacesAndNewlines)`. An empty optional field becomes nil.
2. A cleaned field with a scalar in `CharacterSet.controlCharacters` is invalid.
3. Check in this order. Each failure returns `.invalid(reason:)` with the field name only, such as `"entity"`. Never put a field value in the reason.
    1. `entity` and `documentType`: nil, or 1 to 80 characters.
    2. `filingReason`: required, 1 to 200 characters.
    3. `tags`: clean each tag and drop the empty ones. At most 10 tags, each at most 40 characters.
    4. `dateEvidence`: nil or at most 300 characters. Required when `datePrecision` is not `.none`.
    5. `documentDate`: nil when `datePrecision` is `.none`. Otherwise it matches the pattern of its precision: `day` is `^\d{4}-\d{2}-\d{2}$`, `month` is `^\d{4}-\d{2}$`, `year` is `^\d{4}$`. The month is 1 to 12. A `day` date is a real date: make `DateComponents` with `calendar = Calendar(identifier: .gregorian)` and `timeZone`, and check `isValidDate`.
    6. `documentDate` is not later than the filing day: format `filingDate` as `yyyy-MM-dd` with a `DateFormatter` (gregorian calendar, `en_US_POSIX` locale, `timeZone`). Compare `documentDate` with the same number of leading characters of that string, as strings: it must be `<=`.
    7. `category`: `CategoryName.check(category, in: categories)`. `.existing(let found)` uses `found.name`, with `newCategory: false`. `.new(let name)` uses `name`, with `newCategory: true`. `.notAllowed` and `.refused` are invalid.
4. Return `.valid(cleaned, newCategory:)`. `providerAndModel` stays as it is.

## Example

On 2026-12-22, `"2026-12"` with `month` is valid, and `"2027-01"` with `month` is invalid. The category `"bank documents"` becomes `"Banks"`.

## Done when

The three tests in `ResultValidationTests` pass, and no test that passed before fails.
