# CLERK-012-T01-SUB1: Make, write and restore a backup

**Status:** Ready
**Parent:** [CLERK-012-T01](CLERK-012-T01-backup-file.md)
**Files:** `ClerkKit/Sources/ClerkStorage/SettingsBackup.swift`
**Tests:** `aBackupHoldsTheProfilesWithNoBookmarkAndWatchingOff`

## Goal

`SettingsBackup.make` copies the profiles with no folder bookmarks, `encoded` writes the JSON, and `restoredProfiles` gives the profiles to save after a restore.

## Current state

- `SettingsBackup.swift` has `BackupProfile`, `BackupError` and `SettingsBackup`. Four functions call `fatalError`. This task replaces three of them: `make`, `encoded` and `restoredProfiles`. Leave `decode` as it is. Keep the names, signatures, coding keys and doc comments.
- `Profile` (in `ClerkModel`): `profileID`, `name`, `ingestFolder: Data`, `ingestFolderPath`, `ingestAccess: FolderAccess`, `archiveRoot: Data`, `archiveRootPath`, `archiveAccess`, `enabled`, `linkedProfileID: UUID?`, `ownSettings: ProfileSettings`, and an init with each of them in this order.
- `ProfileSettings` is a struct with many fields, among them `var watchInBackground: Bool`. Never make a new `ProfileSettings`: copy the one you have and change one field, as below.

## Changes

1. `make(from:now:)`: for each profile, in order:
   ```swift
   var settings = profile.ownSettings
   settings.watchInBackground = false
   ```
   then a `BackupProfile` with `profile.profileID`, `profile.name`, `profile.ingestFolderPath`, `profile.archiveRootPath`, `profile.enabled`, `profile.linkedProfileID` and `settings`. Return `SettingsBackup(formatVersion: currentFormat, exportedAt: now, profiles: ...)`.
2. `encoded()`: a `JSONEncoder` with `outputFormatting = [.prettyPrinted, .sortedKeys]` and `dateEncodingStrategy = .iso8601`, then `try encoder.encode(self)`.
3. `restoredProfiles()`: for each `BackupProfile`, copy its `settings` the same way (`var settings = backupProfile.settings`, then `settings.watchInBackground = false`), then a `Profile` with `ingestFolder: Data()`, `ingestAccess: .needsFolderAccess`, `archiveRoot: Data()`, `archiveAccess: .needsFolderAccess`, the saved paths, `enabled`, `linkedProfileID`, and `ownSettings: settings`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The test `aBackupHoldsTheProfilesWithNoBookmarkAndWatchingOff` passes, and no test that passed before fails.
