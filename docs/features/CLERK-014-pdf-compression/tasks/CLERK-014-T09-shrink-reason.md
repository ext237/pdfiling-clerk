# CLERK-014-T09: Why a PDF was filed unchanged

**Status:** Ready
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R09, R14
**Files:** `ClerkKit/Sources/ClerkEngine/PDFShrink.swift`, `ClerkKit/Sources/ClerkEngine/FilingPipeline+Shrink.swift`
**Tests:** `ShrinkOutcomeTests`, `PDFShrinkTests`, `FilingShrinkTests`, `ConvertFilingTests`

## Goal

When the steps run out of time, when the new file fails the checks, or when it cannot be written, the PDF is filed as it is and the Filing Log reason says why.

## Current state

- `ShrinkOutcome` (in `ShrinkOutcome.swift`, do not change it) has the cases `.smaller(ShrinkResult)`, `.unchanged` and `.failed(reason:)`, and the reasons `ShrinkOutcome.timedOut`, `.failedCheck` and `.unwritable`.
- In `PDFShrink.swift`, `attempt(...)` is a stub that calls `shrink(...)`. `shrink(...)` holds the steps and returns nil in every case that is not a smaller file.
- `FilingPipeline+Shrink.swift`: `shrink(_:plan:profile:)` calls `PDFShrink.shrink`. `FilingPipeline` has `shrinkTimeLimit`.

## Changes

1. Move the body of `PDFShrink.shrink` into `attempt` (remove the stub comment), returning a `ShrinkOutcome`:
   - The first `guard` (off, no size, marked, protected) and the folder that cannot be made: `.unchanged`.
   - `rebuildPages` returns nil (out of time): `.failed(reason: ShrinkOutcome.timedOut)`.
   - Split the `guard !steps.isEmpty, document.write(to: tagged), PDFTagWriter.write(...)`: no steps gives `.unchanged`; a write that fails gives `.failed(reason: ShrinkOutcome.unwritable)`.
   - Split the last `guard`: no page change and qpdf did not rewrite it (`final == tagged && rebuilt.steps.isEmpty`) gives `.unchanged`; no size, or `checks` fails, gives `.failed(reason: ShrinkOutcome.failedCheck)`; not smaller and not searchable gives `.unchanged`.
   - Remove the temporary folder in every case that is not `.smaller`, as now.
   - The result: `.smaller(ShrinkResult(...))`.
2. `shrink` keeps its signature and doc comment and becomes one statement: `await attempt(...same arguments...).result`.
3. `FilingPipeline+Shrink.swift`: call `PDFShrink.attempt(pdf, settings: profile.compression, tags: plan.tags, appData: appData, qpdf: qpdf, timeLimit: shrinkTimeLimit)`. On `.failed(let reason)` add `reason` to the end of `plan.reason` the way `result.reasonSuffix` is added, and return nil. On `.unchanged` return nil. On `.smaller(let result)` do what it does now.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `ShrinkOutcomeTests`, `PDFShrinkTests`, `FilingShrinkTests` and `ConvertFilingTests` tests pass, and no test that passed before fails.
