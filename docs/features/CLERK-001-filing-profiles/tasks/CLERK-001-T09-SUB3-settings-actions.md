# CLERK-001-T09-SUB3: Settings actions

**Status:** Ready
**Parent:** [CLERK-001-T09](CLERK-001-T09-profile-settings.md)
**Files:** `ClerkKit/Sources/ClerkApp/SettingsModel.swift`
**Tests:** `addRenameDisableAndRemove`, `aRefusedActionSetsTheMessage`, `linksAndModels`

## Goal

The actions of `SettingsModel` save through `SettingsStore`, keep `profiles` up to date, and set `errorMessage`.

## Current state

- `SettingsModel` (`@MainActor`, `@Observable`) has `profiles`, `installedModels`, `errorMessage`, and the private `store: SettingsStore` (an actor), `bookmarks: FolderBookmarks` and `listModels`. `message(for:)` and `linkChoices(for:)` work. Keep every name, signature and doc comment. Add one `private` helper, `perform`, as below.
- `SettingsStore` methods, each `async throws(SettingsStoreError)` from outside the actor: `load()`, `addProfile(_ draft: ProfileDraft) -> Profile`, `renameProfile(id:to:) -> Profile`, `setEnabled(id:to:using:) -> Profile`, `removeProfile(id:)`, `setLink(profileID:to:) -> Profile`, `chooseFolder(id:folder:url:using:) -> Profile`, `updateOwnSettings(profileID:to:) -> Profile`, `effectiveSettings(profileID:) -> ProfileSettings`. `await store.profiles` gives the saved profiles.
- `bookmarks.folderRef(for: URL) throws(FolderBookmarkError) -> FolderRef`. `ProfileDraft(name:ingestFolder:archiveRoot:linkedProfileID:)`. `OllamaAddress.check(_:) -> URL?`.

## Changes

Folders from the folder picker are security-scoped. In `addProfile` and `chooseFolder`, before the store call, start the scope of each URL and stop it after: `let started = url.startAccessingSecurityScopedResource()` and `defer { if started { url.stopAccessingSecurityScopedResource() } }`.


1. Add:
    ```swift
    /// Runs `action`, then reads the saved profiles. Sets `errorMessage`. Returns true when the action passed.
    @discardableResult
    private func perform(_ action: () async throws(SettingsStoreError) -> Void) async -> Bool {
        do throws(SettingsStoreError) {
            try await action()
            profiles = await store.profiles
            errorMessage = nil
            return true
        } catch {
            errorMessage = Self.message(for: error)
            return false
        }
    }
    ```
2. `load()`: `await perform { try await store.load() }`.
3. `addProfile`: inside `perform`: make the two `FolderRef`s with `bookmarks.folderRef(for:)`; a `FolderBookmarkError` becomes `throw SettingsStoreError.folderBookmarkFailed(error)`. Then `_ = try await store.addProfile(ProfileDraft(name: name, ingestFolder: ingestRef, archiveRoot: archiveRef, linkedProfileID: nil))`. Return the result of `perform`.
4. `rename`: `_ = try await store.renameProfile(id: id, to: name)` in `perform`.
5. `setEnabled`: `_ = try await store.setEnabled(id: id, to: enabled, using: bookmarks)` in `perform`.
6. `remove`: `try await store.removeProfile(id: id)` in `perform`.
7. `setLink`: `_ = try await store.setLink(profileID: id, to: source)` in `perform`.
8. `chooseFolder`: `_ = try await store.chooseFolder(id: id, folder: folder, url: url, using: bookmarks)` in `perform`.
9. `setModel`: in `perform`: `guard let profile = profiles.first(where: { $0.profileID == id }) else { throw SettingsStoreError.profileNotFound(id) }`; `var settings = profile.ownSettings`; `settings.ollamaModel = model`; `_ = try await store.updateOwnSettings(profileID: id, to: settings)`.
10. `refreshModels(for:)`: `let settings = try? await store.effectiveSettings(profileID: id)`. When `settings` is nil, or `OllamaAddress.check(settings.ollamaAddress)` is nil, set `installedModels = []`. Else `installedModels = await listModels(address).sorted()`.

## Done when

The 3 tests in `SettingsModelTests` pass, and no test that passed before fails.
