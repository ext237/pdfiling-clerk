# CLERK-001-T04-SUB1: Check both folders of a profile before each PDF

**Status:** Done
**Parent:** [CLERK-001-T04](CLERK-001-T04-access-check-before-each-pdf.md)
**Files:** `ClerkKit/Sources/ClerkStorage/FolderAccessVerification.swift`
**Tests:** `FolderAccessVerificationTests`

## Goal

`FolderAccess.verify(profile, codec:)` checks both folders of a profile again, each time it is called. It returns `.ready` with both folder URLs, or `.refused` with each folder that failed. It never writes a file, never makes or saves a bookmark, and keeps no state between calls.

## Current state

- `FolderAccessVerification.swift` has the types `VerifiedFolder` and `FolderVerification`, the public `verify(_:)`, and a stub body of `package static func verify(_ profile: Profile, codec: any BookmarkCodec) -> FolderVerification`. Keep every name, signature, access level, and the public `verify(_:)` body.
- `Profile` (in `ClerkModel`) has `profileID`, `ingestFolder: Data`, `ingestAccess: FolderAccess`, `archiveRoot: Data`, `archiveAccess: FolderAccess`.
- `FolderBookmarks` (in `FolderBookmarks.swift`, same module) has these `static` helpers. Call them, do not change them:
    - `resolvedBookmark(_ bookmark: Data, codec: any BookmarkCodec) -> ResolvedBookmark?`. `ResolvedBookmark` has `url: URL`.
    - `canonicalURL(_ url: URL) -> URL?`, `isInTrash(_ url: URL) -> Bool`, `isFolderAndNotLink(_ url: URL) -> Bool`, `isReachable(_ url: URL) -> Bool`, `opensWithOpendir(_ url: URL) -> Bool`.

## Changes

1. Add to the `extension FolderAccess`:

    ```swift
    /// Checks one folder: the 7 folder steps of CLERK-001-R32. Returns nil at the first failed step.
    static func verifiedFolder(
        _ bookmark: Data,
        storedAccess: FolderAccess,
        folder: ProfileFolder,
        codec: any BookmarkCodec
    ) -> VerifiedFolder?
    ```

    Its body, in this order, returning `nil` at the first failure:
    1. `storedAccess == .ready`.
    2. `let resolved = FolderBookmarks.resolvedBookmark(bookmark, codec: codec)` is not nil. `let codecURL = resolved.url`.
    3. `let didStart = codecURL.startAccessingSecurityScopedResource()`, then at once `defer { if didStart { codecURL.stopAccessingSecurityScopedResource() } }`. `didStart` is not a check: go on when it is false.
    4. `let canonical = FolderBookmarks.canonicalURL(codecURL)` is not nil.
    5. `FolderBookmarks.isInTrash(canonical)` is false.
    6. `FolderBookmarks.isFolderAndNotLink(canonical)` is true.
    7. `FolderBookmarks.isReachable(canonical)` is true.
    8. `FolderBookmarks.opensWithOpendir(canonical)` is true.
    9. Return `VerifiedFolder(folder: folder, url: codecURL, canonicalURL: canonical)`. Use `codecURL` itself; never build a URL from a path.
2. Replace the stub body of `verify(_:codec:)`:
    - `let ingest = verifiedFolder(profile.ingestFolder, storedAccess: profile.ingestAccess, folder: .ingestFolder, codec: codec)`.
    - `let archive = verifiedFolder(profile.archiveRoot, storedAccess: profile.archiveAccess, folder: .archiveRoot, codec: codec)`. Always check both, also when the ingest folder fails.
    - Both not nil: `.ready(profileID: profile.profileID, ingest: ingest, archive: archive)`.
    - Else: `.refused(profileID: profile.profileID, failedFolders: ...)` with `.ingestFolder` when `ingest` is nil, then `.archiveRoot` when `archive` is nil.
3. Delete the comment line `/// Stub of the task author. CLERK-001-T04 replaces the body.`
4. Do not call `FolderBookmarks.resolve` or `FolderBookmarks.passesFolderChecks`. Do not read `ingestFolderPath`, `archiveRootPath`, `enabled`, or `linkedProfileID`. Do not use `isStale`. No cache, no file writes.

## Examples

| Ingest folder | Archive root | Result |
| --- | --- | --- |
| Unchanged | Unchanged | `ready` |
| Renamed (stale bookmark) | Unchanged | `ready`, new canonical path |
| Unchanged | Moved into `.Trash` | `refused`, `[.archiveRoot]` |
| In `.Trash`, symbolic link at old path | In `.Trash` | `refused`, `[.ingestFolder, .archiveRoot]` |
| Random bytes as bookmark | Unchanged | `refused`, `[.ingestFolder]` |
| Stored access `needsFolderAccess` | Unchanged | `refused`, `[.ingestFolder]` |

## Done when

All tests in `FolderAccessVerificationTests` pass, and all other tests still pass.
