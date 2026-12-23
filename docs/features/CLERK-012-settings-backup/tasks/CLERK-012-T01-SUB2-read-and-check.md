# CLERK-012-T01-SUB2: Read and check a backup

**Status:** Ready
**Parent:** [CLERK-012-T01](CLERK-012-T01-backup-file.md)
**Files:** `ClerkKit/Sources/ClerkStorage/SettingsBackup.swift`
**Tests:** `aBackupReadsBackAndRestoresWithEachFolderToChooseAgain`, `aBackupThatBreaksARuleIsRefusedWithTheFirstProblem`

## Goal

`SettingsBackup.decode` reads a backup file and refuses one that is too large, unreadable, newer, or breaks a profile rule.

## Current state

- `SettingsBackup.swift`: `make`, `encoded` and `restoredProfiles` work. `decode` calls `fatalError`. Replace only `decode`, and add `private` helpers, each at most 40 lines. Keep the names, signatures and doc comments.
- `decode` is declared `throws(BackupError)`: every `throw` in it must throw a `BackupError`, and each `try` of a call that throws another error must be inside a `do`/`catch` that throws a `BackupError`.
- `ProfileName.validate(_ raw: String, existingNames: [String]) throws(ProfileNameError) -> String` (in `ClerkModel`) throws `.empty`, `.tooLong(count:)` or `.duplicate(existing:)`. Use it; do not write your own name rules.
- `CategoryName.problem(_ name: String) -> CategoryNameProblem?` gives nil when a folder name is allowed.
- `BackupProfile` has `profileID`, `name`, `linkedProfileID` and `settings` (`settings.categories` is `[FilingCategory]`, each with `name` and `removed`).

## Changes

1. `decode(_ data:)`:
   ```swift
   if data.count > maxBytes { throw .tooLarge }
   let format: Int
   do {
       format = try JSONDecoder().decode(FormatOnly.self, from: data).formatVersion
   } catch {
       throw .unreadable
   }
   if format > currentFormat { throw .newerFormat(format) }
   let decoder = JSONDecoder()
   decoder.dateDecodingStrategy = .iso8601
   let backup: SettingsBackup
   do {
       backup = try decoder.decode(SettingsBackup.self, from: data)
   } catch {
       throw .unreadable
   }
   try check(backup)
   return backup
   ```
   with `private struct FormatOnly: Decodable { let formatVersion: Int }` and the coding key `format_version`.
2. `private static func check(_ backup: SettingsBackup) throws(BackupError)`:
   - First, for all profiles: two profiles with the same `profileID` throw `.invalid("two profiles have the same ID.")`.
   - Then profile by profile, in order, with `names` = the names of the profiles before this one:
     - `ProfileName.validate(profile.name, existingNames: names)` in a `do`/`catch`. `.empty` throws `.invalid("a profile has no name.")`. `.tooLong` throws `.invalid("the profile name \"<name>\" is too long.")`. `.duplicate` throws `.invalid("two profiles are named \"<name>\".")`. `<name>` is `profile.name`.
     - A `linkedProfileID` that is no `profileID` in the backup throws `.invalid("the profile \"<name>\" is linked to a profile that is not in the backup.")`.
     - Each category that is not `removed` and has `CategoryName.problem(category.name) != nil` throws `.invalid("the profile \"<name>\" has a folder named \"<folder>\" that is not allowed.")`.
     - Then add `profile.name` to `names`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests `aBackupReadsBackAndRestoresWithEachFolderToChooseAgain` and `aBackupThatBreaksARuleIsRefusedWithTheFirstProblem` pass, and no test that passed before fails.
