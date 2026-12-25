# CLERK-015-T09: Filing step

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R08, CLERK-015-R09
**Files:** `ClerkKit/Sources/ClerkEngine/FilingPipeline+Convert.swift`
**Tests:** `ConvertFilingTests`

## Goal

`processConverted(_:kind:profile:)` turns a file into a PDF and files that PDF in place of the original.

## Current state

- `FilingPipeline+Convert.swift` has the stub `processConverted`. Keep the name, the signature and the doc comment. Add private helpers in the same file.
- `FilingPipeline.process(_:profile:)` in `FilingPipeline.swift` already calls `processConverted` for a file whose kind is on. Read `process` first: `processConverted` does the same steps, with the converted PDF for reading, naming and the destination check, and the original as the source of the move.
- `FileConversion.convert(_:kind:paper:into:)` (main actor, throws `ConversionError` with a `reason`) and `PaperSize.paper()` are in ClerkText.
- `MovePlan.replacement` is a `MoveReplacement(file:original:originalCopies:)`: the staged move publishes that file in place of a copy of the source, then handles the source as `original` says. The replacement file must already hold the tags and the app data: write them with `PDFTagWriter.write(tags:appData:to:) -> Bool`.

## Changes

Write it like this, split into private helpers so no function is long:

```swift
guard let fingerprint = FileSteps.sha256(of: original) else {
    throw StagedMoveError.fileStep(reason: "The file cannot be read.")
}
let work = FileManager.default.temporaryDirectory.appendingPathComponent("clerk-convert-\(UUID().uuidString)")
try? FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: work) }
let pdf: URL
do {
    pdf = try await FileConversion.convert(original, kind: kind, paper: PaperSize.paper(), into: work)
} catch let error as ConversionError {
    throw StagedMoveError.fileStep(reason: error.reason)
}

let prepared = await preparation.prepare(fileAt: pdf, ocrPageLimit: profile.ocrPageLimit, firstPages: profile.firstPages)
let classified = try await classifyAndRoute(pdf, prepared: prepared, profile: profile)
let classification = classified.classification
let decision = classified.decision
let newCategory = Self.newCategory(of: classification, decision: decision)
let folder = try checkedFolder(
    for: decision, classification: classification, profile: profile, pdf: pdf, newCategory: newCategory)

var plan = movePlan(original, fingerprint: fingerprint, folder: folder, decision: decision, classification: classification)
let shrunk = await shrink(pdf, plan: &plan, profile: profile)
defer { if let shrunk { try? FileManager.default.removeItem(at: shrunk.file.deletingLastPathComponent()) } }
if shrunk == nil {
    // The converted PDF is the replacement. For a category folder it gets the tags and the app data.
    if let appData = plan.appData, !PDFTagWriter.write(tags: plan.tags, appData: appData, to: pdf) {
        throw StagedMoveError.fileStep(reason: "The converted PDF could not be prepared.")
    }
    plan.replacement = MoveReplacement(
        file: pdf, original: profile.compression.original,
        originalCopies: profile.ingestFolder.appendingPathComponent(OriginalFile.folderName))
}
plan.reason = [plan.reason, "Converted to PDF from a \(kind.logName) file."].filter { !$0.isEmpty }.joined(separator: " ")
let destination = try StagedMove(log: log).move(plan, name: { suffix in
    determineName(for: decision, classification: classification, pdf: pdf, rename: profile.renameFiles, suffix: suffix)
})
if case .category(let category) = decision.place {
    addToIndex(destination, fingerprint: fingerprint, source: original, category: category,
               prepared: prepared, classification: classification, profile: profile)
}
learn(from: classified, prepared: prepared, profile: profile)
let logged = FilingDecision(place: decision.place, outcome: decision.outcome, reason: plan.reason)
return PipelineResult(destination: destination, decision: logged, newCategory: newCategory, filedBy: classified.filedBy)
```

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `ConvertFilingTests` tests pass, and no test that passed before fails.
