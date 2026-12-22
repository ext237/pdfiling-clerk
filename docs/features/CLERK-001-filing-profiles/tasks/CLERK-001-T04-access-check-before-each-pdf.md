# CLERK-001-T04: Access check before each PDF

`FolderAccess.verify(profile)` checks both folders of a profile again before each PDF, and refuses the profile when one folder fails.

**Status:** Done
**Subtasks:** [SUB1](CLERK-001-T04-SUB1-verify-both-folders.md)
**Feature:** [CLERK-001-FEATURE.md](../CLERK-001-FEATURE.md)
**Type:** feature
**Covers:** CLERK-001-R32, CLERK-001-S02, CLERK-001-S05
**Automates:** None. CLERK-001-Q12 step 3 needs the engine, which CLERK-004 adds.
**Depends on:** CLERK-001-T03
**Estimate:** 30 min
**Tier:** t4. Row 1 applies: `verify` is the access check that decides if the engine can act on the folders of a profile. The map row says t3, so the map needs `--sync-map` after approval.
**Patterns:** None. The task changes no screen.
**Invariants:** (1) `verify` gives `ready` only when both folders pass the 7 folder steps of **Changes** at the time of the call. (2) Each call checks the folders again, and never keeps a result from an earlier call. (3) A `ready` result has the exact URL of the codec in `url`, and its `realpath` form in `canonicalURL`. (4) `verify` never reads the stored paths, never makes or saves a bookmark, and never writes a file. (5) Each security scope that `verify` starts, it stops before it returns, on each path.
**Ready check:** Not done.

## Goal

The engine calls `FolderAccess.verify(profile)` before it starts each PDF. The result gives the scoped folder URLs for the PDF, or the folders that failed, so that the engine skips the profile.

## Requirements

**CLERK-001-R32** [security] When the engine starts each PDF, the app must first verify the access to both folders of the profile.
**Why:** Access can end during a run, for example when the user disconnects a drive. CLERK-001-R07 applies when the access fails.

**CLERK-001-S02** (security case) Folder replaced with a symbolic link. The folder moves to the Trash, and a symbolic link to `~/Documents` takes its old path. The app does not follow the link. The bookmark resolves to the folder in the Trash, so the ingest folder is `needs_folder_access`. The app files no PDF.

## Current state

- `ClerkKit/Sources/ClerkStorage/FolderBookmarks.swift` (added by CLERK-001-T03): `FolderBookmarks.resolve(_:)` returns the `realpath` URL with no security scope. A sandboxed caller cannot start a scope on that URL. So this task resolves the bookmark with the codec, and keeps the codec URL. Its checks are `internal static` functions of `FolderBookmarks`: `resolvedBookmark(_:codec:)`, `canonicalURL(_:)`, `isInTrash(_:)`, `isFolderAndNotLink(_:)`, `isReachable(_:)`, and `opensWithOpendir(_:)`. Its `resolve` runs `realpath` before it starts the scope. Do not change this file.
- `ClerkKit/Sources/ClerkModel/Profile.swift` (added by CLERK-001-T02): `enum FolderAccess` with `ready` and `needsFolderAccess`, and `Profile` with `ingestFolder`, `ingestAccess`, `archiveRoot`, and `archiveAccess`. Do not change this file.
- `ClerkKit/Sources/ClerkStorage/FolderAccessVerification.swift`: compiling stubs of the types of this task, added by the task author. The stub `verify` refuses both folders.
- `ClerkKit/Tests/ClerkStorageTests/FolderAccessVerificationTests.swift`: the acceptance tests of this task. They compile and fail against the stub.
- `ClerkKit/Tests/ClerkStorageTests/FolderBookmarkTests.swift` (added by CLERK-001-T03): it defines `FolderState`, `makeFolder`, `canonicalPath`, and `FailingCodec`. The new test file uses them.
- No `ClerkEngine` target exists yet. CLERK-004 adds the engine.

## Changes

- `ClerkKit/Sources/ClerkStorage/FolderAccessVerification.swift` (new; the stub exists): keep each name, access level, and signature of the stub. Replace the body of `package static func verify(_ profile: Profile, codec: any BookmarkCodec) -> FolderVerification`. [src: new]
- Public types, as in the stub: [src: new]
    - `struct VerifiedFolder: Equatable, Sendable` with `folder: ProfileFolder`, `url: URL`, and `canonicalURL: URL`. [src: new]
    - `enum FolderVerification: Equatable, Sendable` with `ready(profileID: UUID, ingest: VerifiedFolder, archive: VerifiedFolder)` and `refused(profileID: UUID, failedFolders: [ProfileFolder])`. [src: new]
    - `extension FolderAccess` with `public static func verify(_ profile: Profile) -> FolderVerification`. It calls the package overload with `SystemBookmarkCodec()`. Do not change this body. [src: new]
- Add `static func verifiedFolder(_ bookmark: Data, storedAccess: FolderAccess, folder: ProfileFolder, codec: any BookmarkCodec) -> VerifiedFolder?` in the same extension. It runs the 7 folder steps below, in this order. It returns `nil` at the first failed step. [src: CLERK-001-R32, CLERK-001-R07, CLERK-001-S02]
    1. `storedAccess` is `.ready`. A stored `.needsFolderAccess` fails, also when the folder opens now. Only the `SettingsStore` refresh or **Choose Folder** sets the access back to `ready`. [src: CLERK-001-R07]
    2. `FolderBookmarks.resolvedBookmark(bookmark, codec: codec)` is not `nil`. Call its URL the codec URL. [src: CLERK-001-R32]
    - Start the scope: call `startAccessingSecurityScopedResource()` on the codec URL. Put the stop in a `defer` at once: call `stopAccessingSecurityScopedResource()` when the start returned true. Do not use the return value as a check. Run steps 3 to 7 inside this scope. [src: new]
    - Reason: in the App Sandbox, `realpath` and the file checks of a bookmarked folder outside the container work only while the scope is active. T03 runs `realpath` before the scope, and `agent-logs/notices.md` records that order as a sandbox risk. This task does not copy that order. [src: new]
    3. `FolderBookmarks.canonicalURL(<codec URL>)` is not `nil`. Call its result the canonical URL. [src: new]
    4. `FolderBookmarks.isInTrash(<canonical URL>)` is false. [src: CLERK-001-S02, CLERK-001-R29]
    5. `FolderBookmarks.isFolderAndNotLink(<canonical URL>)` is true. [src: CLERK-001-S02]
    6. `FolderBookmarks.isReachable(<canonical URL>)` is true. [src: CLERK-001-R29]
    7. `FolderBookmarks.opensWithOpendir(<canonical URL>)` is true. [src: CLERK-001-R07]
    - Do not call `FolderBookmarks.passesFolderChecks` or `FolderBookmarks.resolve`. They start the scope after `realpath`. [src: new]
    - On success, return `VerifiedFolder(folder: folder, url: <codec URL>, canonicalURL: <canonical URL>)`. The `url` is the URL object of the codec, unchanged. Never rebuild it from a path. [src: new]
- A stale bookmark that resolves and passes the steps is accessible, the same as in `FolderBookmarks.resolve` and CLERK-001-R08. `verify` ignores `isStale`. It never makes or saves a new bookmark. [src: CLERK-001-R08]
- A renamed or moved folder is accepted when the bookmark follows it and the 7 steps pass. The `canonicalURL` is then the new place of the folder. [src: CLERK-001-R08]
- `verify` calls `verifiedFolder` for the ingest folder, then for the archive root. It always checks both folders, also when the first one fails. [src: CLERK-001-R32]
    - Both not `nil`: return `.ready(profileID: profile.profileID, ingest: <ingest>, archive: <archive>)`. [src: new]
    - Else: return `.refused(profileID: profile.profileID, failedFolders: <each failed folder>)`. The order is `.ingestFolder`, then `.archiveRoot`. [src: new]
- `verify` does not look at `profile.enabled` or `profile.linkedProfileID`. The engine runs only enabled profiles. [src: new]
- `verify` keeps no state between calls. Do not add a cache. [src: CLERK-001-R32]
- `verify` does not leave a security scope open. The `defer` of step 2 stops the scope on each path, also when a later step fails. The engine starts its own scope on `VerifiedFolder.url` for the time of the PDF. [src: new]

## Data and examples

| Ingest folder | Archive root | Result |
| --- | --- | --- |
| Unchanged | Unchanged | `ready` |
| Renamed, so the bookmark is stale | Unchanged | `ready`, with the new canonical path. No bookmark is saved. |
| Unchanged | Moved into `.Trash` | `refused`, `[.archiveRoot]` |
| Moved into `.Trash`, with a symbolic link at the old path | Moved into `.Trash` | `refused`, `[.ingestFolder, .archiveRoot]` |
| Random bytes as bookmark data | Unchanged | `refused`, `[.ingestFolder]` |
| Unchanged, stored access `needs_folder_access` | Unchanged | `refused`, `[.ingestFolder]` |

A folder under `/var/folders/...` gives `url` from the codec, such as `/var/folders/ab/T/Inbox/`, and `canonicalURL` `/private/var/folders/ab/T/Inbox/`.

## Errors

- A folder fails a step: no error is thrown. `verify` returns `.refused` with that folder. [src: CLERK-001-R32]
- A stale bookmark: no error, and no new bookmark. The `SettingsStore` refresh saves a new bookmark, as CLERK-001-T03 says. [src: CLERK-001-R08]
- `verify` does not change `settings.json`. The caller sets `needs_folder_access` with `SettingsStore.refreshFolderAccess(id:using:)`, as CLERK-001-R07 says. [src: CLERK-001-R07, docs/project/architecture.md]

## Controls

**Access:** Folder access comes only from the security-scoped bookmark of the profile. The stored path is display data, and `verify` does not read it. [src: CLERK-001-S01, docs/project/architecture.md]
**Input:** Stored bookmark data and stored access fields are untrusted. Each folder that fails one of the 7 folder steps of **Changes** is refused. Step 1 refuses each stored `needs_folder_access`. [src: CLERK-001-S02, CLERK-001-R29]
**Output:** None. The code returns values to Swift callers and shows nothing.
**Data:** The URLs are Personal. The code writes no log line and no file. [src: docs/features/CLERK-001-filing-profiles/CLERK-001-FEATURE.md]
**Limits:** Each call opens at most 2 folder handles, one for each folder, and closes each one before it returns. It never lists folder contents. [src: new]

## Acceptance tests

**Test file:** `ClerkKit/Tests/ClerkStorageTests/FolderAccessVerificationTests.swift`
**Run:** `swift test --package-path ClerkKit --filter FolderAccessVerificationTests`

Each test makes a new temporary container folder, and deletes it at the end. The tests run without the App Sandbox, so they cannot show that a scope starts. CLERK-001-Q05 tests the signed app by hand.

1. `readyProfileGivesTheCodecURLAndTheCanonicalURL`
    - Kind: example
    - Given: folders `Folders/Inbox` and `Folders/Archive`. A profile with the bookmark bytes `[1]` and `[2]`, the stored paths `/Users/Shared/Documents` and an empty text. `MapCodec` resolves `[1]` to the `Inbox` URL and `[2]` to the `Archive` URL, both under `/var`.
    - When: `FolderAccess.verify(profile, codec:)` runs. Then the public `FolderAccess.verify` runs with real bookmarks of the 2 folders.
    - Then: the first result is `.ready` with `url` equal to each codec URL and `canonicalURL` equal to `URL(fileURLWithPath: <realpath>, isDirectory: true)`.
    - Then: the second result is `.ready` with the `realpath` of each folder. The bytes of `settings.json` do not change.
2. `eachFolderStateGivesTheExpectedVerification`
    - Kind: property
    - Given: each pair of the 8 `FolderState` values, 64 pairs, one container each. Also 100 seeded random ingest bookmarks of 0 to 512 bytes. Also a good profile with a stored ingest access `needsFolderAccess`, and one with both stored fields `needsFolderAccess`.
    - When: `FolderAccess.verify` runs on each profile.
    - Then: rule: the result is `.ready` only when both states are `normal` or `renamed`, with the `realpath` of each folder now. Each other result is `.refused` with each failed folder, ingest folder first.
    - Then: each random bookmark gives `.refused(..., [.ingestFolder])`. The stored fields give `[.ingestFolder]` and `[.ingestFolder, .archiveRoot]`.
3. `accessIsCheckedAgainBeforeEachPdf`
    - Kind: property
    - Given: profile "Work" saved with real bookmarks.
    - When: `verify` runs 4 times on the same `Profile` value. Call 1 is as saved. Call 2 is after the archive moves into `.Trash`.
    - When: call 3 is after the ingest folder moves into `.Trash`, with a symbolic link to `Documents` at its old path. Call 4 is after both folders move back.
    - Then: rule: each result agrees with the folders at that call: `.ready`, `[.archiveRoot]`, `[.ingestFolder, .archiveRoot]`, `.ready`.
    - Then: the bytes and the modification date of `settings.json` are the same before and after.

## Keep working

- `ClerkKit/Tests/ClerkStorageTests/FolderBookmarkTests.swift`: all tests pass, with no change to the file.
- `ClerkKit/Tests/ClerkStorageTests/SettingsStoreTests.swift`: all tests pass, with no change to the file.
- `FolderBookmarks.resolve(_:)` and `FolderBookmarks.folderRef(for:)` keep their signatures.

## Not in this task

- The engine call of `verify` before each PDF, and the skip of a refused profile. Done in CLERK-004, which adds `ClerkEngine`.
- Saving `needs_folder_access` after a refusal. The app calls `SettingsStore.refreshFolderAccess(id:using:)`, in CLERK-006.
- CLERK-001-S05, links inside a selected folder. Done in CLERK-004 intake.
- The symbolic-link check on the codec URL before `realpath` (Advisory D1 of CLERK-001-T03). A new task.

## Questions

**Q1** (author, 2026-12-20) Gap: "refuses the folder until a refresh or Choose Folder". The task asks if the engine must use a folder at once when it opens again.
Answer (coordinator): No. The state table of CLERK-001-FEATURE returns a folder from `needs_folder_access` to `ready` only when the user selects the folder again, and CLERK-001-R19 skips the profile until then. The task stays as written.

## Work log

Add a row when a session ends before the task is done, and when an approach fails. The next session reads this log first, so that it does not try a failed approach again.

| Date | What was tried | Result | Next step |
| --- | --- | --- | --- |
