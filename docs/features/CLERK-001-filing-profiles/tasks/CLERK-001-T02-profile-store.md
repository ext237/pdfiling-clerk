# CLERK-001-T02: Profile store

A new profile saves to `settings.json` in the App Group container with its default settings, and a reader without write access gets the same profiles.

**Status:** Done
**Feature:** [CLERK-001-FEATURE.md](../CLERK-001-FEATURE.md)
**Type:** feature
**Covers:** CLERK-001-R02, CLERK-001-R17, CLERK-001-R28, CLERK-001-R31, CLERK-001-S06
**Automates:** CLERK-001-Q14 step 2
**Depends on:** CLERK-001-T01
**Estimate:** 60 min
**Tier:** t2. The task adds a target, 2 model files, and a store with file errors. It does not fit the 4-file limit of `t1`.
**Patterns:** None.
**Ready check:** Review agent, 2026-12-19. Design check: reviewer, 2026-12-19.
**Done record:** 2026-12-20, commit 611c1a2, 523 code lines, 214 test lines, review: Approved with Advisories (no Blocking or Major findings)

## Goal

`SettingsStore` adds a profile, gives it the default settings and the 15 starter categories, and writes it to `settings.json`. `SettingsReader` reads the same profiles and never writes. A failed write keeps the last saved profiles.

## Requirements

**CLERK-001-R02** When the user saves a new profile, the app must require a name, an ingest folder, and an archive root.

**CLERK-001-R17** The app must store the profiles in a location that the command-line tool can read while the app is closed.
**Why:** The command-line tool uses the settings of the app (spec section 6.4). The tool uses the same folder access as the app (CLERK-001-O02).

**CLERK-001-R28** When the user saves a new profile with no link, the app must give it the defaults and the starter categories.
**Why:** Spec section 16 gives the defaults. Spec section 10 gives the 15 starter categories.

**CLERK-001-R31** If the app cannot write the profile store, then the app must keep the last saved profiles and show the error.

**CLERK-001-S06** (security case) Command-line tool cannot change a profile. Run each command-line command. The stored profile data is the same before and after.

The defaults of spec section 16 that are profile settings:

| Setting | Field | Default | Source |
| --- | --- | --- | --- |
| Number of first pages sent | `first_pages` | 3 | CLERK-002-FEATURE |
| Readable characters for workable first pages | `readable_threshold` | 120 | CLERK-002-FEATURE |
| OCR limit | `ocr_page_limit` | 25 | CLERK-002-FEATURE |
| Classification mode | `mode` | `offline` | CLERK-003 **Data** |
| Ollama address | `ollama_address` | `http://localhost:11434` | CLERK-003 **Data** |
| Background watch | `watch_in_background` | `false` | CLERK-001-R13, CLERK-011 **Data** |

Spec section 10 gives the 15 starter categories, in this order:

1. Banks
2. Credit Cards
3. Taxes
4. Investments and Retirement
5. Water
6. Electricity
7. Gas
8. Internet and Phone
9. Housing
10. Insurance
11. Medical and Dental
12. Vehicles
13. Employment and Benefits
14. Receipts and Warranties
15. Legal and Personal Records

## Current state

These files exist after CLERK-001-T01:

- `ClerkKit/Package.swift` (added by CLERK-001-T01): the manifest, with the `ClerkModel` target and the `ClerkModelTests` target.
- `ClerkKit/Sources/ClerkModel/ProfileName.swift` (added by CLERK-001-T01): `ProfileName.validate(_:existingNames:) throws(ProfileNameError) -> String`. This task calls it for the name.
- `ClerkKit/Tests/ClerkStorageTests/SettingsStoreTests.swift`: the acceptance tests of this task. They do not compile until this task adds the types.
- `docs/project/architecture.md`, section "Shared state and locks", names `settings.json`, `SettingsStore`, and `SettingsReader`, and the atomic write rule.

## Changes

- `ClerkKit/Package.swift` (added by CLERK-001-T01): add the library target `ClerkStorage`, with `dependencies: ["ClerkModel"]`. Add its product: `.library(name: "ClerkStorage", targets: ["ClerkStorage"])`. Add the test target `ClerkStorageTests`, with `dependencies: ["ClerkStorage", "ClerkModel"]`. [src: docs/project/architecture.md]
- `ClerkKit/Sources/ClerkModel/Profile.swift` (new): add these types. Each is `public`, `Codable`, `Equatable`, and `Sendable`. Each struct has a `public init` with each stored property, in order. [src: docs/features/CLERK-001-filing-profiles/CLERK-001-FEATURE.md, new]
    - `struct Profile`: `profileID: UUID`, `name: String`, `ingestFolder: Data`, `ingestFolderPath: String`, `ingestAccess: FolderAccess`, `archiveRoot: Data`, `archiveRootPath: String`, `archiveAccess: FolderAccess`, `enabled: Bool`, `linkedProfileID: UUID?`, `ownSettings: ProfileSettings`. [src: docs/features/CLERK-001-filing-profiles/CLERK-001-FEATURE.md]
    - The properties and the JSON keys are the fields of the feature's **Data** section, one for one. `ingestFolder` and `archiveRoot` hold the bookmark data. [src: docs/features/CLERK-001-filing-profiles/CLERK-001-FEATURE.md]
    - `struct FolderRef`: `bookmark: Data`, `path: String`, `access: FolderAccess`. It is the input type of `ProfileDraft`. `Profile` does not store it. [src: new]
    - `enum FolderAccess: String`: `ready = "ready"`, `needsFolderAccess = "needs_folder_access"`. [src: new]
- `ClerkKit/Sources/ClerkModel/ProfileSettings.swift` (new): add these types. They have the conformances and inits of `Profile`. [src: CLERK-001-R28, docs/features/CLERK-007-filing-categories/CLERK-007-FEATURE.md, new]
    - `struct ProfileSettings`: `text: TextSettings`, `mode: ClassificationMode`, `ollamaAddress: String`, `watchInBackground: Bool`, `categories: [FilingCategory]`. [src: docs/features/CLERK-011-cli-and-background/CLERK-011-FEATURE.md, new]
    - `static func defaults(profileID: UUID) -> ProfileSettings` on `ProfileSettings`. It gives the defaults of **Requirements**, and a `FilingCategory` for each starter name. [src: new]
    - `struct TextSettings`: `ocrPageLimit: Int`, `firstPages: Int`, `readableThreshold: Int`. Add `static let defaults = TextSettings(ocrPageLimit: 25, firstPages: 3, readableThreshold: 120)`. [src: new]
    - `enum ClassificationMode: String`: `offline = "offline"`, `online = "online"`, `localRules = "local_rules"`. [src: new]
    - `struct FilingCategory`: `id: UUID`, `profileID: UUID`, `name: String`, `checked: Bool`, `removed: Bool`, `source: CategorySource`. A starter category has `checked` true, `removed` false, `source` `.starter`, a new `id`, and the `profileID` of its profile. Do not use the name `Category`. The `ObjectiveC` module, which Foundation imports, has a `Category` type. [src: new]
    - `enum CategorySource: String`: `starter`, `user`, `model`, `found`. [src: new]
    - `static let starterCategoryNames: [String]` on `FilingCategory`: the 15 names in the order of **Requirements**. [src: new]
- JSON keys: each type in `Profile.swift` and `ProfileSettings.swift` has explicit `CodingKeys`. The keys are the snake_case names in **Data and examples**. Do not use `keyEncodingStrategy` or `keyDecodingStrategy`: `convertFromSnakeCase` turns `profile_id` into `profileId`, not `profileID`. [src: new]
- `ClerkKit/Sources/ClerkStorage/SettingsFile.swift` (new): `struct SettingsFile: Codable, Equatable, Sendable` with `schemaVersion: Int` (key `schema_version`, value `1`) and `profiles: [Profile]` (key `profiles`). Mark it `package`, not `public`, and give it an explicit `package init(schemaVersion:profiles:)`. The memberwise init is only `internal`. [src: new]
- `ClerkKit/Sources/ClerkStorage/SettingsStore.swift` (new): add these public types. [src: CLERK-001-R02, CLERK-001-R31, new]
    - `struct ProfileDraft: Sendable`: `name: String`, `ingestFolder: FolderRef?`, `archiveRoot: FolderRef?`, `linkedProfileID: UUID?`, with a `public init` that takes each property in this order. [src: CLERK-001-R02, CLERK-001-R31, new]
    - `enum ProfileField: String, Sendable`: `name = "name"`, `ingestFolder = "ingest_folder"`, `archiveRoot = "archive_root"`. [src: CLERK-001-R02, CLERK-001-R31, new]
    - `enum SettingsStoreError: Error, Equatable, Sendable`: `missingFields([ProfileField])`, `invalidName(ProfileNameError)`, `profileNotFound(UUID)`, `writeFailed(path: String)`, `readFailed(path: String)`. [src: CLERK-001-R02, CLERK-001-R31, new]
    - `actor SettingsStore`. [src: CLERK-001-R02, CLERK-001-R31, new]
    - `static let fileName = "settings.json"` on `SettingsStore`. [src: CLERK-001-R02, CLERK-001-R31, new]
    - `init(containerURL: URL)` on `SettingsStore`. The store reads and writes only the file `settings.json` in `containerURL`. [src: CLERK-001-R02, CLERK-001-R31, new]
    - `private(set) var profiles: [Profile]` on `SettingsStore`. It starts as `[]`. It holds the last saved profiles, in the order of the file. [src: CLERK-001-R02, CLERK-001-R31, new]
    - `func load() throws(SettingsStoreError)` on `SettingsStore`. It reads the file into `profiles`. When the file does not exist, `profiles` is `[]` and no error occurs. [src: new]
    - When `addProfile` or `renameProfile` runs before `load()` has run, it calls `load()` first. So a write never replaces saved profiles that the store did not read. [src: CLERK-001-R02, CLERK-001-R31, new]
    - `func addProfile(_ draft: ProfileDraft) throws(SettingsStoreError) -> Profile` on `SettingsStore`. [src: CLERK-001-R02, CLERK-001-R31, new]
    - `func renameProfile(id: UUID, to name: String) throws(SettingsStoreError) -> Profile` on `SettingsStore`. [src: CLERK-001-R02, CLERK-001-R31, new]
- `addProfile` does these steps in this order. [src: CLERK-001-R02, CLERK-001-R03, CLERK-001-R28, new]
    1. It lists each missing value, in the order name, ingest folder, archive root. A name is missing when it is empty after trimming `CharacterSet.whitespacesAndNewlines`. A folder is missing when it is `nil`. When the list is not empty, it throws `.missingFields(list)`. [src: CLERK-001-R02, CLERK-001-R03, CLERK-001-R28, new]
    2. It calls `ProfileName.validate(draft.name, existingNames:)` with the names of all profiles. A `ProfileNameError` becomes `.invalidName(error)`. [src: CLERK-001-R02, CLERK-001-R03, CLERK-001-R28, new]
    3. It makes a `Profile` with a new `profileID`, the validated name, `enabled` true, and the draft's `linkedProfileID`. It copies `bookmark`, `path`, and `access` of each draft `FolderRef` into the three fields of that folder. The settings are `ProfileSettings.defaults(profileID:)`. A linked profile also gets the defaults. The app ignores them while the link is on. [src: CLERK-001-R02, CLERK-001-R03, CLERK-001-R28, new]
    4. It writes the profiles plus the new profile. Only after the write succeeds, it appends the new profile to `profiles` and returns it. [src: CLERK-001-R02, CLERK-001-R03, CLERK-001-R28, new]
- `renameProfile` finds the profile by `id`, or throws `.profileNotFound(id)`. It validates the name with the names of the other profiles. Then it writes, and changes `profiles` only after the write succeeds. [src: CLERK-001-R03, CLERK-001-R31, new]
- The write: encode with `JSONEncoder`, with `outputFormatting` `[.prettyPrinted, .sortedKeys]`. [src: docs/project/architecture.md, new]
    - Create a temporary file `.settings.json.<UUID>.tmp` in `containerURL`. Use `FileManager.createFile(atPath:contents:attributes:)` with `[.posixPermissions: 0o600]`. [src: docs/project/architecture.md, new]
    - Then rename it over `settings.json` with `rename(2)` from Darwin. The rename replaces the old file in one step. [src: docs/project/architecture.md, new]
    - When a step fails, delete the temporary file and throw `.writeFailed(path:)`. `profiles` and `settings.json` keep the last saved profiles. [src: docs/project/architecture.md, new]
- `ClerkKit/Sources/ClerkStorage/SettingsReader.swift` (new): `public struct SettingsReader: Sendable`. [src: CLERK-001-R17, CLERK-001-S06, new]
    - `public init(containerURL: URL)`. [src: CLERK-001-R17, CLERK-001-S06, new]
    - `public func profiles() throws(SettingsStoreError) -> [Profile]`. It reads the file `settings.json` in `containerURL`. A missing file gives `[]`. [src: CLERK-001-R17, CLERK-001-S06, new]
    - `SettingsReader` has no method that writes, and it does not open the file for writing. The command-line tool gets only this type (`docs/project/architecture.md`, "Not allowed"). [src: CLERK-001-R17, CLERK-001-S06, new]

## Data and examples

`addProfile` gets this draft, in an empty container folder:

```swift
ProfileDraft(
    name: " Personal ",
    ingestFolder: FolderRef(bookmark: Data([1, 2, 3]), path: "/Users/test/PDFs", access: .ready),
    archiveRoot: FolderRef(bookmark: Data([4, 5]), path: "/Users/test/PDFs", access: .ready),
    linkedProfileID: nil
)
```

Then `settings.json` in the container has this content. The UUIDs are examples. The bookmark data is Base64, the `JSONEncoder` default for `Data`. The `categories` list has 15 items; one is shown.

```json
{
  "profiles" : [
    {
      "archive_access" : "ready",
      "archive_root" : "BAU=",
      "archive_root_path" : "/Users/test/PDFs",
      "enabled" : true,
      "ingest_access" : "ready",
      "ingest_folder" : "AQID",
      "ingest_folder_path" : "/Users/test/PDFs",
      "name" : "Personal",
      "own_settings" : {
        "categories" : [
          { "checked" : true, "id" : "6F1C0D2E-0000-4000-8000-000000000001", "name" : "Banks",
            "profile_id" : "0B5E1A77-0000-4000-8000-000000000000", "removed" : false, "source" : "starter" }
        ],
        "mode" : "offline",
        "ollama_address" : "http://localhost:11434",
        "text" : { "first_pages" : 3, "ocr_page_limit" : 25, "readable_threshold" : 120 },
        "watch_in_background" : false
      },
      "profile_id" : "0B5E1A77-0000-4000-8000-000000000000"
    }
  ],
  "schema_version" : 1
}
```

The key of `linkedProfileID` is `linked_profile_id`. The encoder leaves out the key when the value is `nil`, as in this example.

| Type | Keys |
| --- | --- |
| `SettingsFile` | `profiles`, `schema_version` |
| `Profile` | `archive_access`, `archive_root`, `archive_root_path`, `enabled`, `ingest_access`, `ingest_folder`, `ingest_folder_path`, `linked_profile_id`, `name`, `own_settings`, `profile_id` |
| `ProfileSettings` | `categories`, `mode`, `ollama_address`, `text`, `watch_in_background` |
| `TextSettings` | `first_pages`, `ocr_page_limit`, `readable_threshold` |
| `FilingCategory` | `checked`, `id`, `name`, `profile_id`, `removed`, `source` |

## Errors

- A draft with no name, no ingest folder, and no archive root: throws `.missingFields([.name, .ingestFolder, .archiveRoot])`. No file is written. [src: CLERK-001-R02, CLERK-001-Q01]
- A name that breaks CLERK-001-R03: throws `.invalidName(error)` with the error of `ProfileName.validate`. No file is written. [src: CLERK-001-R03]
- The write fails, for example because the container folder is read-only: throws `.writeFailed(path:)` with the path of `settings.json`. `profiles` and the file keep the last saved profiles. [src: CLERK-001-R31]
- `load()` or `SettingsReader.profiles()` cannot decode the file, or `schema_version` is not `1`: throws `.readFailed(path:)` with the file path. [src: new]
- After `load()` throws `.readFailed`, `addProfile` and `renameProfile` throw `.readFailed(path:)` and write nothing. They do not call `load()` again. This stays until an explicit `load()` succeeds. A damaged file is never replaced. CLERK-012 restores a backup. [src: new]
- `renameProfile` with an unknown `id`: throws `.profileNotFound(id)`. [src: new]

## Controls

**Access:** The User role changes profiles through `SettingsStore`. The Command-line tool role gets only `SettingsReader`, which has no write method and opens the file read-only. [src: CLERK-001 **Actors**, CLERK-001-S06]
**Input:** `addProfile` refuses a draft with a missing value (`.missingFields`) and a name outside CLERK-001-R03 (`.invalidName`). The folder rules are not checked here; CLERK-001-T05 adds them. [src: CLERK-001-R02, CLERK-001-R03]
**Output:** None. The store returns values to Swift callers and shows nothing.
**Data:** `name`, the paths, and the bookmarks are Personal. They are stored only in `settings.json` in the container, with POSIX permissions `0o600`. The store writes no log line. [src: docs/features/CLERK-001-filing-profiles/CLERK-001-FEATURE.md, new]
**Limits:** None. The file holds one entry for each profile, and the user creates each profile by hand.

## Acceptance tests

**Test file:** `ClerkKit/Tests/ClerkStorageTests/SettingsStoreTests.swift`
**Run:** `swift test --package-path ClerkKit --filter SettingsStoreTests`

Each test makes a new temporary folder as `containerURL`, and deletes it at the end.

1. `newProfileGetsDefaultsAndStarterCategories`
    - Kind: example
    - Given: an empty container, and the draft in **Data and examples**.
    - When: `addProfile` runs.
    - Then: the profile has the name "Personal", `enabled` true, and `linkedProfileID` `nil`. Its settings have `first_pages` 3, `ocr_page_limit` 25, `readable_threshold` 120, `mode` `.offline`, `ollamaAddress` "http://localhost:11434", and `watchInBackground` false.
    - Then: its 15 categories have the starter names in order. Each has `checked` true, `removed` false, `source` `.starter`, and the profile's `profileID`.
    - Then: `settings.json` has the keys of the table in **Data and examples**, at each level.
2. `missingValuesAreNamedAndNothingIsSaved`
    - Kind: example
    - Given: an empty container.
    - When: `addProfile` gets `ProfileDraft(name: "  ", ingestFolder: nil, archiveRoot: nil, linkedProfileID: nil)`.
    - Then: it throws `.missingFields([.name, .ingestFolder, .archiveRoot])`. `profiles` is `[]`. `settings.json` does not exist.
3. `readerGetsTheSavedProfilesAndNeverWrites`
    - Kind: property
    - Given: 30 drafts from a seeded generator in the test file. Each has a unique name of 1 to 40 characters, and a bookmark of 0 to 64 random bytes.
    - When: `addProfile` saves each draft. Then a new `SettingsReader` on the same container calls `profiles()` 3 times.
    - Then: each `profiles()` result is equal to `store.profiles`, in the same order. The bytes and the modification date of `settings.json` are the same before and after the reads. The file permissions are `0o600`.
4. `failedWriteKeepsTheLastSavedProfiles`
    - Kind: example
    - Automates: CLERK-001-Q14 step 2
    - Given: the store saved "Personal". Then the container folder gets POSIX permissions `0o555`.
    - When: `renameProfile` renames it to "Home".
    - Then: it throws `.writeFailed(path:)` with the path of `settings.json`. `store.profiles` and `SettingsReader.profiles()` both give the name "Personal".

## Keep working

- `ClerkKit/Tests/ClerkModelTests/ProfileNameTests.swift`: all tests pass, with no change to the file.
- `ProfileName.validate(_:existingNames:)` keeps its signature.

## Not in this task

- The App Group identifier, and `ContainerLocation`, which finds the container URL. Done in CLERK-006-T01.
- Bookmark creation and resolution. Done in CLERK-001-T03.
- The Folder layout rules. Done in CLERK-001-T05.
- Links, unlink, and remove. Done in CLERK-001-T06 and CLERK-001-T07.
- Other writes to a profile. Each task adds its own `SettingsStore` method, with the write rules of this task:
    - CLERK-001-T03 replaces a bookmark and sets the access.
    - CLERK-001-T06 sets a link. CLERK-001-T07 removes a profile.
    - CLERK-001-T09 enables and disables a profile.
- The name lists and the online model settings in `ProfileSettings`. Done in the CLERK-003 tasks. A field added later needs a custom `init(from:)` with `decodeIfPresent`, so a file without its key still decodes.
- `interval_seconds`. It is one value for the app, not a profile setting. Done in CLERK-011.
- The error message on screen for R31. Done in CLERK-001-T10.

## Questions

None.

## Work log

Add a row when a session ends before the task is done, and when an approach fails. The next session reads this log first, so that it does not try a failed approach again.

| Date | What was tried | Result | Next step |
| --- | --- | --- | --- |
