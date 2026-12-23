# CLERK-004-T07-SUB2: Process one PDF

**Status:** Ready
**Parent:** [CLERK-004-T07](CLERK-004-T07-routing.md)
**Files:** `ClerkKit/Sources/ClerkEngine/FilingPipeline.swift`
**Tests:** `validPdfIsFiledInItsExistingCategoryFolder`, `newCategoryIsCreatedAndReported`, `problemsGoToReservedFoldersAndKeepTheirName`, `modelFailureLeavesThePdfInPlace`

## Goal

`FilingPipeline.process(_:profile:)` takes one PDF from the ingest folder to its place, with the parts that already work.

## Current state

- `FilingPipeline.swift` has `PipelineProfile`, `PipelineResult`, and `FilingPipeline` with a stub `process`. Keep the names, the signatures and the doc comments. Add `private` helpers, each at most 40 lines.
- These work: `FileSteps.sha256(of:) -> String?`; `preparation.prepare(fileAt:ocrPageLimit:firstPages:) async -> TextPreparationResult`; `classifier.classify(sampleText:categories:entityNames:documentTypes:filingDate:timeZone:) async throws -> ClassificationOutcome`; `FilingRoute.decide(preparation:classification:) -> FilingDecision` (`place` is `.category(String)` or `.reserved(String)`); `FilingName.make(date:entity:documentType:suffix:) -> String?`; `DestinationCheck.check(_:archiveRoot:ingestFolder:categoryNames:otherProfileFolders:) -> DestinationProblem?`; `StagedMove(log:).move(_ plan: MovePlan, name: (Int) -> String?) throws -> URL`; `MovePlan(operationID:source:sourceFingerprint:folder:outcome:reason:providerAndModel:)`.

## Changes

`process`, in order:

1. `guard let fingerprint = FileSteps.sha256(of: pdf)` else throw `StagedMoveError.fileStep(reason: "The PDF cannot be read.")`.
2. `let prepared = await preparation.prepare(fileAt: pdf, ocrPageLimit: profile.ocrPageLimit, firstPages: profile.firstPages)`.
3. When `prepared` is `.textReady(_, let sample)`: `let text = sample.compactMap(\.text).joined(separator: "\n\n")`, and `classification = try await classifier.classify(sampleText: text, categories: profile.categories, entityNames: [], documentTypes: [], filingDate: Date(), timeZone: timeZone)`. Otherwise `classification = nil`. A thrown error goes out as it is, before any file change.
4. `let decision = FilingRoute.decide(preparation: prepared, classification: classification)`.
5. The folder, and the name for each `suffix`:
    - `.category(let name)`: the folder is the existing subfolder of `profile.archiveRoot` whose name equals `name`, ignoring case (list it with `contentsOfDirectory(atPath:)`; `try?`, empty when it fails); when there is none, `profile.archiveRoot.appendingPathComponent(name)`. The name is `FilingName.make(date:entity:documentType:suffix:)` with `documentDate`, `entity` and `documentType` of the classified result.
    - `.reserved(let name)`: the folder is `profile.ingestFolder.appendingPathComponent(name)`. The name keeps the filename: `suffix == 1` gives `pdf.lastPathComponent`; a higher suffix gives `stem + " (\(suffix)).pdf"`, where `stem` is `pdf.deletingPathExtension().lastPathComponent`.
6. `newCategory`: the trimmed result category when the outcome was `.classified(_, newCategory: true)`, else nil.
7. `DestinationCheck.check(folder.appendingPathComponent(first name), archiveRoot: profile.archiveRoot, ingestFolder: profile.ingestFolder, categoryNames: profile.categories.map(\.name) + [newCategory].compactMap { $0 }, otherProfileFolders: profile.otherProfileFolders)`. `.exists` is fine (the move takes the next suffix). Any other problem throws `StagedMoveError.fileStep(reason: "The destination is not allowed.")`.
8. `let destination = try StagedMove(log: log).move(MovePlan(operationID: UUID(), source: pdf, sourceFingerprint: fingerprint, folder: folder, outcome: decision.outcome, reason: decision.reason, providerAndModel: <the classified result's providerAndModel, or nil>), name: <the name of step 5>)`.
9. Return `PipelineResult(destination: destination, decision: decision, newCategory: newCategory)`.

## Done when

The four tests in `FilingPipelineTests` pass, and no test that passed before fails.
