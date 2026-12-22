# CLERK-001-T03: Folder bookmarks

A selected folder saves as a security-scoped bookmark with its resolved path. A stale bookmark is replaced. A lost, trashed, or unreadable folder is `needs_folder_access`.

**Status:** Done
**Feature:** [CLERK-001-FEATURE.md](../CLERK-001-FEATURE.md)
**Type:** feature
**Covers:** CLERK-001-R05, CLERK-001-R06, CLERK-001-R07, CLERK-001-R08, CLERK-001-R23, CLERK-001-R29, CLERK-001-R30, CLERK-001-S01, CLERK-001-S02, CLERK-001-S06
**Automates:** CLERK-001-Q14 step 1
**Depends on:** CLERK-001-T02
**Estimate:** 60 min
**Tier:** t3. The task covers the `[security]` requirements CLERK-001-R05, CLERK-001-R07, and CLERK-001-R29. It adds no permission check, secret, or lock, so row 1 does not apply.
**Patterns:** None. The task changes no screen.
**Invariants:** (1) `FolderBookmarks.resolve` gives `ready` only when the bookmark resolves to a folder that is not a symbolic link, is reachable, opens with `opendir`, and has no path component `.Trash` or `.Trashes`. (2) A resolved path always comes from the bookmark, never from the stored path. (3) The command-line path, `SettingsReader` plus `FolderBookmarks.resolve`, never changes `settings.json`. (4) A failed or refused folder selection never changes `settings.json` or `SettingsStore.profiles`.
**Ready check:** Review agent (reviewer-t3), 2026-12-20. Design check: reviewer-t3, 2026-12-20.
**Done record:** 2026-12-20, commit a9f29c9, 239 code lines, 344 test lines, .agents/runs/CLERK-001-T03/, review: Approved (2 Advisories), security: Approved (1 Advisory)

## Goal

`FolderBookmarks` makes a `FolderRef` from a selected folder and checks a stored bookmark. `SettingsStore` resolves the bookmarks of a profile, saves a renewed bookmark and the new path, sets `needs_folder_access`, and saves a folder that the user selects again.

## Requirements

**CLERK-001-R05** [security] When the user selects a folder, the app must store a security-scoped bookmark and the resolved path of that folder.

**CLERK-001-R06** When the app opens, and when the user enables a profile, the app must resolve the bookmarks of that profile.

**CLERK-001-R07** [security] If the app cannot resolve a bookmark or open its folder, then the app must set that folder to `needs_folder_access`.

**CLERK-001-R08** If a bookmark is stale but resolves, then the app must create a new bookmark for the same folder and save the new bookmark.

**CLERK-001-R23** If the command-line tool finds a stale bookmark, then the command-line tool must use the resolved folder and must not save a new bookmark.

**CLERK-001-R29** [security] If a resolved folder is in the Trash or on an unmounted volume, then the app must set it to `needs_folder_access`.
**Why:** A bookmark follows a folder through a rename or a move, also into the Trash. The app must not file PDFs into the Trash.

**CLERK-001-R30** If the app cannot create a bookmark for a selected folder, then the app must not save the folder, and must show the reason.

**CLERK-001-S01** (security case) Tampered folder data in the profile store. Random bytes in place of the ingest folder bookmark give `needs_folder_access`. A changed `ingest_folder_path` with the real bookmark: the app uses the folder of the bookmark, not the stored path, and shows the resolved path.

**CLERK-001-S02** (security case) Folder replaced with a symbolic link. The folder moves to the Trash, and a symbolic link to `~/Documents` takes its old path. The app does not follow the link. The bookmark resolves to the folder in the Trash, so the folder is `needs_folder_access`.

**CLERK-001-S06** (security case) Command-line tool cannot change a profile. Profile "Work" has a stale bookmark. The stored profile data is the same before and after each command-line command.

## Current state

- `ClerkKit/Sources/ClerkModel/Profile.swift` (added by CLERK-001-T02): `Profile`, `FolderRef(bookmark:path:access:)`, and `FolderAccess` with `ready` and `needsFolderAccess`. Do not change this file.
- `ClerkKit/Sources/ClerkStorage/SettingsStore.swift` (added by CLERK-001-T02): `actor SettingsStore` with `load()`, `addProfile(_:)`, `renameProfile(id:to:)`, the private `loadIfNeeded()`, and the private atomic `write(_:)`. It now also has the case `folderBookmarkFailed(FolderBookmarkError)` in `SettingsStoreError`, and stubs of the 3 methods of this task. The stubs throw.
- `ClerkKit/Sources/ClerkStorage/SettingsReader.swift` (added by CLERK-001-T02): the read-only reader. The command-line tool gets only this type. Do not change this file.
- `ClerkKit/Sources/ClerkStorage/FolderBookmarks.swift`: compiling stubs of the types of this task, added by the task author. Each body is a stub.
- `ClerkKit/Tests/ClerkStorageTests/FolderBookmarkTests.swift`: the acceptance tests of this task. They compile and fail against the stubs.
- `ClerkKit/Tests/ClerkStorageTests/SettingsStoreTests.swift` (added by CLERK-001-T02): it defines `TemporaryContainer` and `SeededGenerator`, which the new test file also uses.

## Changes

- `ClerkKit/Sources/ClerkStorage/FolderBookmarks.swift` (new; the stub exists): keep each name, access level, and signature of the stub. Replace each stub body. [src: new]
- Access levels: `BookmarkCodec`, `ResolvedBookmark`, `SystemBookmarkCodec`, and `FolderBookmarks.init(codec:)` are `package`. They are a test seam, and `docs/project/architecture.md` does not list them as public interface. `FolderBookmarks`, its `public init()`, `folderRef(for:)`, `resolve(_:)`, `FolderBookmarkError`, `FolderResolution`, and `ProfileFolder` are `public`. [src: docs/project/architecture.md]
- `protocol BookmarkCodec: Sendable` with `func makeBookmark(for folder: URL) throws -> Data` and `func resolve(_ bookmark: Data) throws -> ResolvedBookmark`. Tests replace the codec to make bookmark creation fail (CLERK-001-Q14 step 1). [src: CLERK-001-Q14, new]
- `struct ResolvedBookmark: Equatable, Sendable`: `url: URL`, `isStale: Bool`. [src: new]
- `struct SystemBookmarkCodec: BookmarkCodec`: [src: CLERK-001-R05, CLERK-001-R29]
    - `makeBookmark` calls `folder.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)`. [src: CLERK-001-R05]
    - `resolve` calls `URL(resolvingBookmarkData:options:relativeTo:bookmarkDataIsStale:)` with the options `[.withSecurityScope, .withoutMounting]`. The app never mounts a volume to resolve a bookmark. A volume that is not mounted makes the resolution fail. [src: CLERK-001-R29, new]
    - Each thrown error passes up unchanged. [src: new]
- `enum FolderBookmarkError: Error, Equatable, Sendable`: `bookmarkFailed(path: String, reason: String)` and `folderNotAvailable(path: String)`. [src: CLERK-001-R30, new]
- `struct FolderResolution: Equatable, Sendable`: `access: FolderAccess`, `url: URL?`, `isStale: Bool`. [src: new]
- `public struct FolderBookmarks: Sendable`, with `public init()`, which uses `SystemBookmarkCodec()`, and `package init(codec: any BookmarkCodec)`. [src: new]
- `func resolve(_ bookmark: Data) -> FolderResolution` on `FolderBookmarks`. It never writes a file, and it never makes bookmark data. It gives `ready` only when each check below passes, in this order: [src: CLERK-001-R07, CLERK-001-R29, CLERK-001-S02]
    1. `codec.resolve(bookmark)` returns without an error. [src: CLERK-001-R07]
    - Before check 2, replace the resolved URL with `URL(fileURLWithPath: <realpath(3) of its path>, isDirectory: true)`. Each later check, each returned `url`, and each stored path use this canonical form, such as `/private/var/...` for `/var/...`. When `realpath` fails, the check fails. [src: CLERK-001-R33, new]
    2. No path component of the resolved URL is `.Trash` or `.Trashes`, compared without case. This covers the user Trash folder `.Trash` in the home folder, and the Trash folder `.Trashes` of each volume. A user folder named `.Trash` or `.Trashes`, or a folder inside one, is also refused. The app cannot tell it from a Trash folder by its path. [src: CLERK-001-R29, CLERK-001-S02]
    - Call `startAccessingSecurityScopedResource()` after check 2 and before check 3. Run checks 3, 4, and 5 inside the access window. Call `stopAccessingSecurityScopedResource()` after check 5 when the start returned true. Reason: in the App Sandbox, resource values, reachability, and `opendir` of a bookmarked folder work only while the security scope is active. Check 2 reads only the path string. Do not use the return value of the start as a check. Outside the sandbox it returns false for a folder that opens. [src: CLERK-001-R07, new]
    3. The resource values of the resolved URL give `isDirectory` true and `isSymbolicLink` false. When `resourceValues(forKeys:)` throws, or a value is `nil`, the check fails. [src: CLERK-001-S02, new]
    4. `checkResourceIsReachable()` returns true. When it throws, the check fails. [src: CLERK-001-R29]
    5. `opendir` from Darwin opens the folder, with the path from `url.withUnsafeFileSystemRepresentation`. A `nil` result fails the check. Close the handle at once with `closedir`. [src: CLERK-001-R07, new]
- A `ready` result has the resolved URL and the `isStale` value of the codec. Each other result is exactly `FolderResolution(access: .needsFolderAccess, url: nil, isStale: false)`. [src: CLERK-001-R07, new]
- Put each of the 5 checks in its own named `static` function of `FolderBookmarks`, so that a reviewer can read each one alone. Example: `isInTrash(_ url: URL) -> Bool`. This is the rule "Security-sensitive logic: hard rule" of the `code-design` skill. [src: new]
- `func folderRef(for folder: URL) throws(FolderBookmarkError) -> FolderRef` on `FolderBookmarks`: [src: CLERK-001-R05, CLERK-001-R30]
    1. It calls `codec.makeBookmark(for: folder)`. When that throws, it throws `.bookmarkFailed(path: folder.path, reason: error.localizedDescription)`. [src: CLERK-001-R30]
    2. It calls `resolve` on the new bookmark. When the access is not `ready`, it throws `.folderNotAvailable(path: folder.path)`. So a selected folder in the Trash is never saved. [src: CLERK-001-R29, new]
    3. It returns `FolderRef(bookmark: <new bookmark>, path: <resolution url>.path, access: .ready)`. The path is the canonical `realpath` form of `resolve`, such as `/private/var/...` for a folder under `/var/...`. [src: CLERK-001-R05]
- `enum ProfileFolder: String, Sendable`: `ingestFolder = "ingest_folder"`, `archiveRoot = "archive_root"`. [src: new]
- `ClerkKit/Sources/ClerkStorage/SettingsStore.swift` (added by CLERK-001-T02): replace the bodies of the 3 stub methods. Keep them in this file, so that they use the private `write(_:)` and `loadIfNeeded()`. Each method calls `loadIfNeeded()` first. Each method changes `profiles` only after the write succeeds, as `renameProfile` does. [src: CLERK-001-T02, docs/project/architecture.md]
- `func refreshFolderAccess(id: UUID, using bookmarks: FolderBookmarks) throws(SettingsStoreError) -> Profile`. It finds the profile by `id`, or throws `.profileNotFound(id)`. It updates both folders with the folder rule below. It works on a disabled profile too. CLERK-001-T09 calls it after it enables a profile. [src: CLERK-001-R06]
- `func refreshEnabledProfiles(using bookmarks: FolderBookmarks) throws(SettingsStoreError) -> [Profile]`. It updates both folders of each profile with `enabled` true, with the folder rule below. It writes one time for all profiles. It returns all profiles, in file order. The app calls it when it opens. [src: CLERK-001-R06]
- The folder rule, for one folder of one profile: [src: CLERK-001-R07, CLERK-001-R08, CLERK-001-S01]
    1. `bookmarks.resolve(<stored bookmark>)` gives the resolution. [src: CLERK-001-R07]
    2. If the access is `needsFolderAccess`, set the access field to `.needsFolderAccess`. Keep the stored bookmark and the stored path. CLERK-001-T10 shows the stored path as the failed folder. [src: CLERK-001-R07, CLERK-001-R19]
    3. If the access is `ready`, set the access field to `.ready`, and set the path field to the path of the resolved URL. The stored path is never used to find the folder. [src: CLERK-001-S01]
    4. If the access is `ready` and `isStale` is true, call `bookmarks.folderRef(for: <resolved URL>)`. On success, save its bookmark and path. On an error, keep the old bookmark and the `ready` access. The path field still gets the resolved path of step 3. The next refresh tries again. [src: CLERK-001-R08, new]
- When the updated profiles are equal to `profiles`, the refresh methods do not write. [src: new]
- `func chooseFolder(id: UUID, folder: ProfileFolder, url: URL, using bookmarks: FolderBookmarks) throws(SettingsStoreError) -> Profile`. It finds the profile, or throws `.profileNotFound(id)`. It calls `bookmarks.folderRef(for: url)`. A `FolderBookmarkError` becomes `.folderBookmarkFailed(error)`, and nothing is written. On success, it sets the bookmark, path, and access of the named folder only. The access is always `.ready`, because `folderRef(for:)` returns only `ready` references. When the updated profile is equal to the stored profile, it does not write, and returns the stored profile. Otherwise it writes. [src: CLERK-001-R30, CLERK-001-R19]
- The command-line tool resolves with `SettingsReader.profiles()` and `FolderBookmarks.resolve`. Neither writes. When `isStale` is true, the tool uses `url` and saves nothing. This task adds no command-line code. [src: CLERK-001-R23, CLERK-001-S06]

## Data and examples

Before the refresh, `settings.json` holds this profile part. The folder was renamed in Finder from `Inbox` to `Inbox2`.

```json
"ingest_access" : "ready",
"ingest_folder" : "Ym9va0AAAA...",
"ingest_folder_path" : "/Users/test/ClerkTest/Work/Inbox"
```

`refreshFolderAccess(id:using:)` with `FolderBookmarks()` gives a profile, and writes this part. The bookmark data is new, because the old one was stale.

```json
"ingest_access" : "ready",
"ingest_folder" : "Ym9va0BBBB...",
"ingest_folder_path" : "/Users/test/ClerkTest/Work/Inbox2"
```

The same profile after the user moves `Inbox2` to the Trash. The bookmark and the path stay. Only the access changes.

```json
"ingest_access" : "needs_folder_access",
"ingest_folder" : "Ym9va0BBBB...",
"ingest_folder_path" : "/Users/test/ClerkTest/Work/Inbox2"
```

| Folder state after the bookmark was made | `resolve` access | `isStale` |
| --- | --- | --- |
| Unchanged | `ready` | false |
| Renamed in the same folder | `ready` | true |
| Moved into a folder `.Trash` | `needs_folder_access` | false |
| Moved into `.Trashes/501` | `needs_folder_access` | false |
| Moved into `.Trash`, with a symbolic link at the old path | `needs_folder_access` | false |
| Deleted | `needs_folder_access` | false |
| Deleted, and a file at the same path | `needs_folder_access` | false |
| POSIX permissions `0o000` | `needs_folder_access` | false |
| Random bytes as bookmark data | `needs_folder_access` | false |

## Errors

- Bookmark creation fails for a selected folder: `folderRef(for:)` throws `.bookmarkFailed(path:reason:)` with the path of the given URL and the `localizedDescription` of the system error. `chooseFolder` throws `.folderBookmarkFailed` with that error. `settings.json` and `profiles` do not change. CLERK-001-T10 shows the reason. [src: CLERK-001-R30, CLERK-001-Q14]
- The new bookmark of a selected folder does not resolve to `ready`, such as a folder in the Trash: `.folderNotAvailable(path:)` with the path of the given URL. Nothing is written. [src: CLERK-001-R29, new]
- A stored bookmark does not resolve, or a check fails: no error is thrown. The access becomes `needs_folder_access`. [src: CLERK-001-R07]
- A stale bookmark resolves, but the new bookmark cannot be made: no error. The old bookmark stays, and the access is `ready`. [src: CLERK-001-R08, new]
- An unknown `id`: `.profileNotFound(id)`. [src: CLERK-001-T02]
- The write fails: `.writeFailed(path:)`, as in CLERK-001-T02. `profiles` keeps the last saved profiles. [src: CLERK-001-R31]
- After a failed `load()`, each of the 3 methods throws `.readFailed(path:)` and writes nothing, as in CLERK-001-T02. [src: CLERK-001-T02]

## Controls

**Access:** Folder access comes only from the security-scoped bookmark of a saved profile. The stored path is display data, and no code opens it. The Command-line tool role uses only `SettingsReader` and `FolderBookmarks.resolve`, which do not write. [src: docs/project/architecture.md, CLERK-001-S01, CLERK-001-S06]
**Input:** Stored bookmark data is untrusted. Each value that does not resolve to an open, reachable folder outside `.Trash` and `.Trashes`, and that is not a symbolic link, gives `needs_folder_access`. A selected folder that fails these checks is refused with `.folderNotAvailable`. [src: CLERK-001-S01, CLERK-001-S02, CLERK-001-R29]
**Output:** None. The code returns values to Swift callers and shows nothing. CLERK-001-T10 shows the messages.
**Data:** The bookmarks and the paths are Personal. They are stored only in `settings.json`, with the write rules of CLERK-001-T02. The code writes no log line. The `reason` text of `.bookmarkFailed` goes only to the caller. [src: docs/features/CLERK-001-filing-profiles/CLERK-001-FEATURE.md]
**Limits:** `resolve` opens one folder handle and closes it before it returns. It never lists the folder contents. [src: new]

## Acceptance tests

**Test file:** `ClerkKit/Tests/ClerkStorageTests/FolderBookmarkTests.swift`
**Run:** `swift test --package-path ClerkKit --filter FolderBookmarkTests`

Each test makes a new temporary container folder with test folders in it, and deletes it at the end. The tests use the real `SystemBookmarkCodec`. macOS makes security-scoped bookmarks also without the App Sandbox. Two checks need the signed app and are not in these tests: a volume that is not mounted, and the sandbox refusal of a folder with no bookmark. CLERK-001-Q05 tests them by hand.

1. `bookmarkResolvesAfterRestartAndStaleBookmarkIsReplaced`
    - Kind: example
    - Given: folders `Folders/Inbox` and `Folders/Archive`. `folderRef(for:)` makes both references. The store saves profile "Work" with them.
    - When: a new `SettingsStore` calls `refreshEnabledProfiles`. Then `Inbox` is renamed to `Inbox2`, and a third `SettingsStore` calls `refreshFolderAccess`.
    - Then: each reference path is the `realpath` of its folder, the access is `.ready`, and the bookmark is not empty.
    - Then: the first refresh returns `[saved]`, and the bytes of `settings.json` do not change.
    - Then: after the rename, `ingestAccess` is `.ready`, `ingestFolderPath` is the `realpath` of `Inbox2`, and the ingest bookmark differs from the old one. The new bookmark is not stale. The archive bookmark is unchanged. `SettingsReader` gives the same profile.
2. `failedBookmarkCreationSavesNothing`
    - Kind: property
    - Automates: CLERK-001-Q14 step 1
    - Given: the saved profile "Work", and a new folder `Folders/NewArchive`. Five refused selections: `NewArchive` with a codec whose `makeBookmark` throws `CocoaError(.fileReadNoPermission)`, the path `Folders/Missing` that does not exist, and the folders `Folders/.Trash/Old`, `Folders/.TRASHES/501/Old`, and `Folders/.Trash`.
    - When: `chooseFolder` runs for each refused selection, once for `.ingestFolder` and once for `.archiveRoot`. Then it runs with `NewArchive`, `.archiveRoot`, and `FolderBookmarks()`.
    - Then: rule: after each refused call, `profiles` is `[saved]` and the bytes of `settings.json` do not change.
    - Then: the codec case throws `.folderBookmarkFailed(.bookmarkFailed(path: <NewArchive path>, reason: CocoaError(.fileReadNoPermission).localizedDescription))`. The missing path throws `.folderBookmarkFailed(.bookmarkFailed(path: <Missing path>, reason: <a text that is not empty>))`. Each Trash folder throws `.folderBookmarkFailed(.folderNotAvailable(path: <its path>))`.
    - Then: the last call gives `archiveRootPath` equal to the `realpath` of `NewArchive`, `archiveAccess` `.ready`, and an unchanged ingest bookmark. `SettingsReader` gives the same profile.
3. `lostTrashedOrUnreadableFolderNeedsFolderAccess`
    - Kind: property
    - Given: each of the 8 folder states of the table in **Data and examples**, each in its own container. Also 200 seeded random bookmark values of 0 to 512 bytes. Also a profile with random ingest bookmark bytes, and a real archive bookmark with the stored path `/Users/Shared/Documents`.
    - When: `FolderBookmarks().resolve` runs on each bookmark. `refreshFolderAccess` runs on the profile.
    - Then: rule: the access is `ready` only for the unchanged and the renamed folder. A `ready` URL has the `realpath` of the folder now. Each random value gives `FolderResolution(access: .needsFolderAccess, url: nil, isStale: false)`.
    - Then: the profile gets `ingestAccess` `.needsFolderAccess` with its stored bytes and path kept. Its `archiveRootPath` is the `realpath` of the archive folder, not `/Users/Shared/Documents`.
4. `commandLineResolvesStaleBookmarksAndNeverWrites`
    - Kind: property
    - Given: 12 profiles, `P0` to `P11`. A seeded generator puts each ingest folder in one state: unchanged, renamed, moved into `.Trash`, or deleted.
    - When: 3 times, a new `SettingsReader` reads the profiles, and `FolderBookmarks().resolve` runs on both bookmarks of each profile.
    - Then: rule: the access agrees with the table, `isStale` is true only for a renamed folder, and a `ready` URL is the `realpath` of the folder now. Each archive root is `ready`.
    - Then: the bytes and the modification date of `settings.json` are the same before and after.

## Keep working

- `ClerkKit/Tests/ClerkStorageTests/SettingsStoreTests.swift`: all tests pass, with no change to the file.
- `ClerkKit/Tests/ClerkModelTests/ProfileNameTests.swift`: all tests pass, with no change to the file.
- `SettingsStore.addProfile(_:)`, `SettingsStore.renameProfile(id:to:)`, and `SettingsReader.profiles()` keep their signatures.

## Not in this task

- `FolderAccess.verify(profile)` before each PDF. Done in CLERK-001-T04.
- The Folder layout rules, and the path compare after links and case (CLERK-001-R33). Done in CLERK-001-T05.
- The folder picker, drag and drop, and the enable switch. Done in CLERK-001-T09.
- The messages and the **Choose Folder** action on screen. Done in CLERK-001-T10.
- The command-line commands. Done in the CLERK-011 tasks.

## Questions

None.

## Work log

Add a row when a session ends before the task is done, and when an approach fails. The next session reads this log first, so that it does not try a failed approach again.

| Date | What was tried | Result | Next step |
| --- | --- | --- | --- |
| 2026-12-20 | Task author: checked rename staleness on this Mac (Xcode 27.3) with a security-scoped bookmark, 20 runs. | `bookmarkDataIsStale` was true in 20 of 20 runs. A move into `.Trash` also gives stale true, but `resolve` reports false for each `needs_folder_access` result. | None. The tests use a rename to make a stale bookmark. |
