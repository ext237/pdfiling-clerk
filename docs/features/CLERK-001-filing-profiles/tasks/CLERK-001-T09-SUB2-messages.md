# CLERK-001-T09-SUB2: Settings messages and link choices

**Status:** Ready
**Parent:** [CLERK-001-T09](CLERK-001-T09-profile-settings.md)
**Files:** `ClerkKit/Sources/ClerkApp/SettingsModel.swift`
**Tests:** `eachErrorHasAMessage`

## Goal

`SettingsModel.message(for:)` gives the text that Settings shows for each `SettingsStoreError`, and `linkChoices(for:)` lists the profiles a profile may link to.

## Current state

- `SettingsModel.swift` has `SettingsModel` with stub methods. Change only `message(for:)` and `linkChoices(for:)` in this subtask. Keep the names, the signatures and the doc comments.
- `ProfileNameError` and `FolderLayoutBlock` each have `message: String`. `ProfileField` cases: `name`, `ingestFolder`, `archiveRoot`.

## Changes

1. `message(for:)`, a `switch` on `error`:
    - `.missingFields(let fields)`: `"Choose " + fields.map { ... }.joined(separator: ", ") + "."`, where `.name` is "a name", `.ingestFolder` is "an ingest folder", and `.archiveRoot` is "an archive root".
    - `.invalidName(let nameError)`: `nameError.message`.
    - `.profileNotFound`: "The profile no longer exists."
    - `.writeFailed(let path)`: "The settings cannot be saved in \(path)."
    - `.readFailed(let path)`: "The settings cannot be read from \(path)."
    - `.folderBookmarkFailed`: "PDFiling Clerk cannot use that folder. Choose it again."
    - `.linkRefused`: "That link is not allowed."
    - `.folderLayoutBlocked(let blocks)`: `blocks.map(\.message).joined(separator: " ")`.
2. `linkChoices(for id:)`: return `profiles.filter { $0.profileID != id && $0.linkedProfileID == nil }`.

## Done when

The test `eachErrorHasAMessage` passes, and no test that passed before fails.
