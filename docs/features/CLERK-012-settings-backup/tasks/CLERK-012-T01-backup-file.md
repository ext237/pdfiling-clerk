# CLERK-012-T01: Settings backup file

**Status:** Split
**Subtasks:** [SUB1](CLERK-012-T01-SUB1-make-and-restore.md), [SUB2](CLERK-012-T01-SUB2-read-and-check.md)
**Feature:** [CLERK-012](../CLERK-012-FEATURE.md)
**Covers:** CLERK-012-R03, CLERK-012-R04, CLERK-012-R05, CLERK-012-R06, CLERK-012-R07, CLERK-012-R08, CLERK-012-R11, CLERK-012-R12
**Files:** `ClerkKit/Sources/ClerkStorage/SettingsBackup.swift`
**Tests:** `SettingsBackupTests`

## Goal

`SettingsBackup` makes a backup of the profiles with no folder bookmarks, writes and reads it as JSON, checks it, and gives the profiles to save after a restore.

## Current state

- `SettingsBackup.swift` has `BackupProfile`, `BackupError` (with `message`), and `SettingsBackup` with four functions that call `fatalError`. Keep the names, signatures, coding keys and doc comments. Add `private static` helpers, each at most 40 lines.
- `Profile` (in `ClerkModel`): `profileID`, `name`, `ingestFolder: Data`, `ingestFolderPath`, `ingestAccess: FolderAccess`, `archiveRoot: Data`, `archiveRootPath`, `archiveAccess`, `enabled`, `linkedProfileID: UUID?`, `ownSettings: ProfileSettings`, and an init with each of them in this order.
- `ProfileSettings` has `var watchInBackground: Bool` and `var categories: [FilingCategory]`. `FilingCategory` has `name` and `removed`.
- `FolderAccess` has `.ready` and `.needsFolderAccess`.
- `ProfileName.validate(_ raw: String, existingNames: [String]) throws(ProfileNameError) -> String` throws `.empty`, `.tooLong(count:)` or `.duplicate(existing:)`.
- `CategoryName.problem(_ name: String) -> CategoryNameProblem?` gives nil when a folder name is allowed.

## Changes

1. `make(from:now:)`: a `BackupProfile` for each profile, with the paths, `enabled`, `linkedProfileID`, and `settings` = `ownSettings` with `watchInBackground = false`. `formatVersion` is `currentFormat`, `exportedAt` is `now`.
2. `encoded()`: a `JSONEncoder` with `outputFormatting = [.prettyPrinted, .sortedKeys]` and `dateEncodingStrategy = .iso8601`.
3. `decode(_:)`, in this order:
   - `data.count > maxBytes` throws `.tooLarge`.
   - First decode only the format: a `private struct FormatOnly: Decodable { let formatVersion: Int }` with the coding key `format_version`. A decode failure throws `.unreadable`. A format above `currentFormat` throws `.newerFormat(format)`.
   - Decode `SettingsBackup` with `dateDecodingStrategy = .iso8601`. A failure throws `.unreadable`.
   - Then `try check(backup)`, and return the backup.
4. `private static func check(_ backup: SettingsBackup) throws(BackupError)`, profile by profile, in order:
   - Two profiles with the same `profileID`: `.invalid("two profiles have the same ID.")`.
   - The name: call `ProfileName.validate(profile.name, existingNames: <names of the profiles before it>)`. On `.empty`: `.invalid("a profile has no name.")`. On `.tooLong`: `.invalid("the profile name \"<name>\" is too long.")`. On `.duplicate`: `.invalid("two profiles are named \"<name>\".")`, with this profile's name.
   - A `linkedProfileID` that is not the `profileID` of a profile in the backup: `.invalid("the profile \"<name>\" is linked to a profile that is not in the backup.")`.
   - Each category that is not `removed` and whose `CategoryName.problem(category.name)` is not nil: `.invalid("the profile \"<name>\" has a folder named \"<folder>\" that is not allowed.")`.
   - Check the ID rule for all profiles first, then the other rules profile by profile.
5. `restoredProfiles()`: a `Profile` for each `BackupProfile`, with `ingestFolder: Data()`, `archiveRoot: Data()`, both accesses `.needsFolderAccess`, the saved paths, `enabled`, `linkedProfileID`, and `ownSettings` = `settings` with `watchInBackground = false`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `SettingsBackupTests` pass, and no test that passed before fails.
