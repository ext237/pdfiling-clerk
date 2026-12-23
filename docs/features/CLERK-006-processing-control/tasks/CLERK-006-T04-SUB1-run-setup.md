# CLERK-006-T04-SUB1: Run setup

**Status:** Ready
**Parent:** [CLERK-006-T04](CLERK-006-T04-main-window.md)
**Files:** `ClerkKit/Sources/ClerkEngine/RunSetup.swift`
**Tests:** `enabledProfilesBecomeRunProfiles`, `aLinkedProfileUsesTheSettingsOfItsSource`, `aFolderThatDoesNotOpenKeepsTheProfileOut`, `aMissingModelOrABadAddressGivesAnEmptyModelOrNoAddress`

## Goal

`RunSetup.make(from:open:)` turns the saved profiles into the profiles of one run.

## Current state

- `RunSetup.swift` has `RunSetup` with a stub `make`. Keep the names, the signatures and the doc comments. Add `private static` helpers, each at most 40 lines.
- These work: `ProfileLinks.effectiveSettings(of:in:) -> ProfileSettings`; `OllamaAddress.check(_ text: String) -> URL?` (in `ClerkClassify`, nil for an address that is not loopback); `RunProfile(name:modelName:scan:pipeline:)`; `ScanProfile(profileID:ingestFolder:archiveRoot:)`; `PipelineProfile(ingestFolder:archiveRoot:categories:otherProfileFolders:ocrPageLimit:firstPages:)`.
- `Profile` has `profileID`, `name`, `ingestFolder` (bookmark `Data`), `ingestFolderPath`, `archiveRoot` (bookmark `Data`), `archiveRootPath`, `enabled`. `ProfileSettings` has `text.ocrPageLimit`, `text.firstPages`, `ollamaAddress`, `ollamaModel: String?`, `categories`.

## Changes

1. Add `import ClerkClassify` to the file.
2. `make`: for each profile of `saved`, in order, with `enabled == true`:
    1. `let ingest = open(profile.ingestFolder)` and `let archive = open(profile.archiveRoot)`. When either is nil, append `profile.name` to `needFolderAccess` and go on with the next profile.
    2. `let settings = ProfileLinks.effectiveSettings(of: profile, in: saved)`.
    3. `let others`: for each other profile of `saved` (any state, a different `profileID`), in order, `URL(fileURLWithPath: other.ingestFolderPath)`, then `URL(fileURLWithPath: other.archiveRootPath)`.
    4. Append `RunProfile(name: profile.name, modelName: settings.ollamaModel ?? "", scan: ScanProfile(profileID: profile.profileID, ingestFolder: ingest, archiveRoot: archive), pipeline: PipelineProfile(ingestFolder: ingest, archiveRoot: archive, categories: settings.categories, otherProfileFolders: others, ocrPageLimit: settings.text.ocrPageLimit, firstPages: settings.text.firstPages))`.
    5. When `OllamaAddress.check(settings.ollamaAddress)` gives a URL, set `ollamaAddresses[profile.profileID]` to it.
3. Return `RunSetup(profiles:ollamaAddresses:needFolderAccess:)`.

## Done when

The 4 tests in `RunSetupTests` pass, and no test that passed before fails.
