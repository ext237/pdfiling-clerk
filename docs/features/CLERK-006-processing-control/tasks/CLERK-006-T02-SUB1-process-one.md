# CLERK-006-T02-SUB1: Process one PDF of a run

**Status:** Ready
**Parent:** [CLERK-006-T02](CLERK-006-T02-processing-controller.md)
**Files:** `ClerkKit/Sources/ClerkEngine/ProcessingController.swift`
**Tests:** `runFilesEachPdfOldestFirstThenReleasesTheLock`, `noProfileOrAHeldLockDoesNotStart`, `modelFailureTurnsProcessingOffAndKeepsThePdf`, `pauseStopsAfterTheCurrentPdf`

## Goal

Build the two private helpers `processOne(_:profileAt:in:log:skipped:onEvent:)` and `adding(_:to:)`. Change nothing else in the file.

## Current state

`run(profiles:onEvent:)`, `requestPause()` and `setState(_:)` work. `run` takes the lock, sets the state, opens the logs, scans, and calls `processOne` for the oldest PDF until it returns a cause. `processOne` and `adding` are stubs.

These work: `pipelineFor(profile, log)` gives a `FilingPipeline`; `try await pipeline.process(pdf, profile: profile.pipeline)` gives a `PipelineResult` (`newCategory: String?`); `StagedMoveError` has `.logUnwritable`, `.diskFull`, `.fileStep(reason:)`, `.sourceChanged`; `OllamaError` is in `ClerkClassify`. `RunProfile`, `PipelineProfile` and `FilingCategory` have memberwise `init`s with the field names of their `let` fields.

## Changes

1. `adding(_:to:)`:

```swift
let category = FilingCategory(
    id: UUID(), profileID: profile.scan.profileID, name: name, checked: true, removed: false, source: .model)
let old = profile.pipeline
let pipeline = PipelineProfile(
    ingestFolder: old.ingestFolder, archiveRoot: old.archiveRoot, categories: old.categories + [category],
    otherProfileFolders: old.otherProfileFolders, ocrPageLimit: old.ocrPageLimit, firstPages: old.firstPages)
return RunProfile(name: profile.name, modelName: profile.modelName, scan: profile.scan, pipeline: pipeline)
```

2. `processOne`, in order:
    1. `let profile = profiles[index]`. `onEvent(.processing(fileName: pdf.lastPathComponent, profileName: profile.name))`.
    2. In a `do`: `let result = try await pipelineFor(profile, log).process(pdf, profile: profile.pipeline)`. `onEvent(.moved(result, profileName: profile.name))`. When `result.newCategory` is a name: `onEvent(.newCategory(name, profileName: profile.name))`, and `profiles[index] = Self.adding(name, to: profile)`. Return nil.
    3. `catch StagedMoveError.logUnwritable`: return `.logUnwritable(profileName: profile.name)`.
    4. `catch StagedMoveError.diskFull`: return `.diskFull`.
    5. `catch StagedMoveError.fileStep(let reason)`: `onEvent(.keptInPlace(fileName: pdf.lastPathComponent, reason: reason))`, `skipped.insert(pdf.path)`, return nil.
    6. `catch StagedMoveError.sourceChanged`: the same, with the reason `"The PDF changed during the move."`.
    7. `catch is OllamaError`: return `.modelNotAvailable(modelName: profile.modelName)`.
    8. `catch`: the same as 5, with the reason `"The PDF could not be processed."`.

## Done when

The four tests in `ProcessingControllerTests` pass, and no test that passed before fails.
