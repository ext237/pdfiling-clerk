# CLERK-004-T07: Routing

**Status:** Ready
**Feature:** [CLERK-004](../CLERK-004-FEATURE.md)
**Covers:** CLERK-004-R13, CLERK-004-R14 (the place)
**Subtasks:** this file (the decision, Done), then [SUB2](CLERK-004-T07-SUB2-process-one-pdf.md) (process one PDF)
**Files:** `ClerkKit/Sources/ClerkEngine/FilingRoute.swift`
**Tests:** `validResultGoesToItsCategory`, `textProblemsGoToTheirReservedFolder`, `incompleteOrInvalidResultsNeedReview`

## Goal

`FilingRoute.decide(preparation:classification:)` gives the place, the outcome and the log reason of one PDF, as the Routing table says.

## Current state

`FilingRoute.swift` has `FilingPlace`, `FilingDecision`, and `FilingRoute` with `passwordFolder`, `reviewFolder` and a stub `decide`. Keep the names, the signatures and the doc comments. `FilingName.make(date:entity:documentType:suffix:) -> String?` (same module) gives nil when the entity or the type is not a valid name.

## Changes

`decide` returns, in this order:

| Input | Place | Outcome | Reason |
| --- | --- | --- | --- |
| `.passwordProtected` | `.reserved(passwordFolder)` | `.passwordProtected` | `The PDF needs a password to open.` |
| `.unreadable` | `.reserved(reviewFolder)` | `.needsReview` | `The PDF has no readable text.` |
| `.tooManyOcrPages` | `.reserved(reviewFolder)` | `.needsReview` | `More pages need OCR than the OCR page limit.` |
| `.textReady` and `classification == nil` | `.reserved(reviewFolder)` | `.needsReview` | `The PDF was not classified.` |
| `.invalidResult(let field)` | `.reserved(reviewFolder)` | `.needsReview` | `The model result is not valid: \(field).` |
| `.classified(let result, _)`, `datePrecision == .none` or `documentDate == nil` | `.reserved(reviewFolder)` | `.needsReview` | `The document has no date.` |
| same, `entity == nil` | `.reserved(reviewFolder)` | `.needsReview` | `The document has no issuer.` |
| same, `documentType == nil` | `.reserved(reviewFolder)` | `.needsReview` | `The document has no document type.` |
| same, `FilingName.make(date:entity:documentType:)` is nil | `.reserved(reviewFolder)` | `.needsReview` | `The issuer or the document type is not a valid name.` |
| any other `.classified(let result, _)` | `.category(result.category)` | `.filed` | `result.filingReason` |

Use a `switch` on `preparation`, and a private helper for the `.classified` rows.

## Done when

The three tests in `FilingRouteTests` pass, and no test that passed before fails.
