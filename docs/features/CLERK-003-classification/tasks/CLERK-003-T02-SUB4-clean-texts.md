# CLERK-003-T02-SUB4: Clean and check the text fields

**Status:** Ready
**Parent:** [CLERK-003-T02](CLERK-003-T02-request-and-result-validation.md)
**Files:** `ClerkKit/Sources/ClerkClassify/ResultValidation.swift`
**Tests:** `validResultIsCleanedAndUsesStoredCategory`, `fieldLimitsAndPathsAreRefused`

## Goal

Build `private static func cleanTexts(_ result: inout ClassificationResult) -> String?`. Change nothing else in the file.

## Current state

`validate` works: it calls `cleanTexts`, then `checkDate`, then checks the category. `cleanTexts` and `checkDate` are stubs that return nil. `ClassificationResult` (module `ClerkModel`) has `var` fields: `dateEvidence: String?`, `entity: String?`, `documentType: String?`, `filingReason: String`, `tags: [String]`, and others.

## Changes

1. Add `private static func clean(_ text: String) -> String`: returns `text.trimmingCharacters(in: .whitespacesAndNewlines)`.
2. Add `private static func hasControl(_ text: String) -> Bool`: true when one of `text.unicodeScalars` is in `CharacterSet.controlCharacters`.
3. Add `private static func cleanOptional(_ text: String?, limit: Int) -> (value: String?, ok: Bool)`: nil gives `(nil, true)`. Otherwise clean it. Empty gives `(nil, true)`. More than `limit` characters, or `hasControl`, gives `(nil, false)`. Else `(cleaned, true)`.
4. `cleanTexts`, in this order. Return the quoted field name at the first failure:
    1. `entity` with limit 80: on failure return `"entity"`, else set `result.entity` to the value.
    2. `documentType` with limit 80: `"document_type"`.
    3. `dateEvidence` with limit 300: `"date_evidence"`.
    4. `filingReason`: clean it. Empty, more than 200 characters, or `hasControl` returns `"filing_reason"`. Else set it.
    5. `tags`: clean each tag, and drop the empty ones. More than 10 tags returns `"tags"`. A tag with more than 40 characters, or with `hasControl`, returns `"tags"`. Else set `result.tags`.
    6. Return nil.

## Example

`entity: " Chase Bank "` becomes `"Chase Bank"`. `documentType: ""` becomes nil. `filingReason: "First line.\nSecond."` returns `"filing_reason"`.

## Done when

The tests `validResultIsCleanedAndUsesStoredCategory` and `fieldLimitsAndPathsAreRefused` pass, and no test that passed before fails.
