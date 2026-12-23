# CLERK-007-T03: Categories in classification

**Status:** Done
**Feature:** [CLERK-007](../CLERK-007-FEATURE.md)
**Covers:** CLERK-007-R05, CLERK-007-R06, CLERK-007-R07, CLERK-007-R11

## Built by other tasks

- R05: `Classifier.classify` sends only checked categories that are not removed (CLERK-003-T02-SUB3). Test: `modelAnswerBecomesValidatedResult`.
- R06: the fixed instructions of `ClassificationRequest` tell the model to use an existing category when one fits.
- R07: `ResultValidation` reports `invalid_result` for an unchecked or removed category (`CategoryName.check` gives `.notAllowed`). Tests: `uncheckedOrRemovedMatchIsNotAllowed`, `badAnswersAreInvalidResults` (Water unchecked, Gas removed).
- R11: `ProcessingController` adds a new category at once, checked, for the next PDF of the run (CLERK-006-T02).

No code of its own.
