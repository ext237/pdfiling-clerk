# CLERK-006-T04-SUB4: Live run engine

**Status:** Ready
**Parent:** [CLERK-006-T04](CLERK-006-T04-main-window.md)
**Files:** `ClerkKit/Sources/ClerkApp/LiveRunEngine.swift`
**Tests:** `noSavedProfileGivesAnEmptyPlanAndNoProfileEnabled`, `prepareCountsTheQueueOfTheSavedProfiles`, `aRunWithAnEmptyQueueFinishesAndReleasesTheLock`, `folderBannerNamesTheProfiles`

## Goal

`LiveRunEngine` is the real `RunEngine`: it reads the saved profiles, opens their folders, adds found folders as categories, counts the queue, and runs the processing controller.

## Current state

- `LiveRunEngine.swift` has the class with stub methods and the private properties `lock`, `session`, `setup` and `controller`. Keep the names, the signatures and the doc comments. Add `private` helpers, each at most 40 lines. Read and write the private properties only inside `lock.withLock { }`.
- These work:
    - `SettingsReader(containerURL:).profiles() throws -> [Profile]` (use `try?`, and an empty list when it throws).
    - `FolderAccessSession()`, with `open(_ bookmark: Data) -> URL?` and `close()`.
    - `RunSetup.make(from:open:) -> RunSetup` with `profiles: [RunProfile]`, `ollamaAddresses: [UUID: URL]`, `needFolderAccess: [String]`.
    - `CategoryScan.scan(archiveRoot:categories:profileID:) -> CategoryScanResult` with `categories`.
    - `IntakeScan.scan(_ profiles: [ScanProfile], skipPaths: Set<String>, now: Date) -> [QueuedPDF]`.
    - `ProcessingController(containerURL:holder:pipelineFor:)`, `run(profiles:onEvent:) async -> StopCause`, `requestPause() async`.
    - `FilingPipeline(preparation: TextPreparation(), classifier: Classifier(client: OllamaClient(address:), model:), log:)`.
    - `RunProfile(name:modelName:scan:pipeline:)` and `PipelineProfile(ingestFolder:archiveRoot:categories:otherProfileFolders:ocrPageLimit:firstPages:)`.

## Changes

1. `folderBanner(_ names:)`: nil when `names` is empty. Else `"PDFiling Clerk cannot open the folders of \(names.joined(separator: ", ")). Choose the folders again in Settings."`.
2. `private static func withFoundFolders(_ profile: RunProfile) -> RunProfile`: `let found = CategoryScan.scan(archiveRoot: profile.scan.archiveRoot, categories: profile.pipeline.categories, profileID: profile.scan.profileID)`. Return a new `RunProfile` with the same values, and `found.categories` as the categories of its pipeline.
3. `prepare()`, in order:
    1. `let saved = (try? SettingsReader(containerURL: containerURL).profiles()) ?? []`.
    2. `let newSession = FolderAccessSession()`. In the lock: `session.close()`, then `session = newSession`.
    3. `let made = RunSetup.make(from: saved, open: newSession.open)`. Make `let profiles = made.profiles.map(Self.withFoundFolders)`. In the lock: `setup = RunSetup(profiles: profiles, ollamaAddresses: made.ollamaAddresses, needFolderAccess: made.needFolderAccess)`.
    4. `let waiting = IntakeScan.scan(profiles.map(\.scan), skipPaths: [], now: Date()).count`.
    5. Return `RunPlan(waiting: waiting, banner: Self.folderBanner(made.needFolderAccess))`.
4. `run(onEvent:)`, in order:
    1. In the lock, read `setup` into `let current`.
    2. `let addresses = current.ollamaAddresses`. `guard let fallback = OllamaAddress.check("http://localhost:11434") else { return .noProfileEnabled }`.
    3. `let made = ProcessingController(containerURL: containerURL, holder: "app", pipelineFor: { profile, log in FilingPipeline(preparation: TextPreparation(), classifier: Classifier(client: OllamaClient(address: addresses[profile.scan.profileID] ?? fallback), model: profile.modelName), log: log) })`. In the lock: `controller = made`.
    4. `let cause = await made.run(profiles: current.profiles, onEvent: onEvent)`.
    5. In the lock: `controller = nil` and `session.close()`. Return `cause`.
5. `requestPause()`: read `controller` in the lock, then `await controller?.requestPause()`.

## Done when

The 4 tests in `LiveRunEngineTests` pass, and no test that passed before fails.
