# CLERK-001-T09-SUB1: Enable and remove

**Status:** Done
**Parent:** [CLERK-001-T09](CLERK-001-T09-profile-settings.md)
**Files:** `ClerkKit/Sources/ClerkStorage/SettingsStoreProfiles.swift`
**Tests:** `disableAndEnableAreSaved`, `removeKeepsTheFilesAndTheOtherProfiles`, `removingALinkedToProfileCopiesItsSettings`

## Goal

`SettingsStore` can enable, disable and remove a profile.

## Current state

- `SettingsStoreProfiles.swift` is an `extension SettingsStore` with stub `setEnabled(id:to:using:)` and `removeProfile(id:)`. Keep the names, the signatures and the doc comments.
- In the same module these work: `try loadIfNeeded()`, `try write(_ newProfiles: [Profile])` (writes `settings.json`), the stored `profiles: [Profile]`, and `try refreshFolderAccess(id:using:) -> Profile` (resolves the bookmarks of one profile and saves).

## Changes

1. `setEnabled`:
    1. `try loadIfNeeded()`. `guard let index = profiles.firstIndex(where: { $0.profileID == id }) else { throw .profileNotFound(id) }`.
    2. `var updated = profiles`, `updated[index].enabled = enabled`, `try write(updated)`, `profiles = updated`.
    3. When `enabled` is true, return `try refreshFolderAccess(id: id, using: bookmarks)`. Else return `updated[index]`.
2. `removeProfile`:
    1. `try loadIfNeeded()`. The same `guard let index`, with `throw .profileNotFound(id)`.
    2. `var updated = profiles`, `let removed = updated.remove(at: index)`.
    3. For each index `i` of `updated` where `updated[i].linkedProfileID == id`: `updated[linkedIndex].ownSettings = removed.ownSettings` and `updated[linkedIndex].linkedProfileID = nil`.
    4. `try write(updated)`, then `profiles = updated`. Do not touch any file or folder of the profile.

## Done when

The 3 tests in `SettingsStoreProfilesTests` pass, and no test that passed before fails.
