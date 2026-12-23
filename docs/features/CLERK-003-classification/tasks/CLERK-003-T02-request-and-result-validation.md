# CLERK-003-T02: Request and result validation

**Status:** Ready
**Feature:** [CLERK-003](../CLERK-003-FEATURE.md)
**Covers:** CLERK-003-R13, CLERK-003-R14, CLERK-003-R17, CLERK-003-R33, CLERK-003-S04 (validation part)
**Subtasks:** [SUB1](CLERK-003-T02-SUB1-result-validation.md) (replaced by [SUB4](CLERK-003-T02-SUB4-clean-texts.md) and [SUB5](CLERK-003-T02-SUB5-check-date.md)), [SUB2](CLERK-003-T02-SUB2-request-builder.md) (request), [SUB3](CLERK-003-T02-SUB3-classifier.md) (classifier and Ollama chat)

## Goal

Each request asks for one result and sends the checked category names and the name lists. Each result passes validation, or the classifier reports `invalid_result`. The PDF text is only data.

## Setup (supervisor, done before the subtasks)

- `ClassificationResult` and `DatePrecision` in `ClerkModel/ClassificationResult.swift`.
- Stubs: `ResultValidation.swift`, `ClassificationRequest.swift` (with the model instructions), `Classifier.swift`, and `OllamaClient.chat`.
- Tests: `ResultValidationTests`, `ClassificationRequestTests`, `ClassifierTests`, and `chatSendsTheRequestAndReturnsTheAnswer` in `OllamaClientTests`.

## Developer choices

- The classifier sends one request, and reports `invalid_result` with no second request (CLERK-003-R33 leaves this to the developer).
- The name lists are parameters. Their store and their update after a filing come with CLERK-003-T07 in milestone 2; until then the engine sends empty lists.

## Done when

All three subtasks are Done.
