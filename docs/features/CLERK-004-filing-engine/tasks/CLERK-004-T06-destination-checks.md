# CLERK-004-T06: Destination checks

**Status:** Ready
**Feature:** [CLERK-004](../CLERK-004-FEATURE.md)
**Covers:** CLERK-004-R17, CLERK-004-R18, CLERK-004-R33, CLERK-004-S01, CLERK-004-S03 (destination part)
**Files:** `ClerkKit/Sources/ClerkEngine/DestinationCheck.swift`
**Tests:** `categoryAndReservedFoldersAreAllowed`, `otherPlacesAreRefused`, `linksAreResolvedBeforeTheCheck`, `noStepOverwritesAFile`

## Goal

`DestinationCheck.check(...)` refuses a destination that exists, that is in a folder of another profile, or that is not a category folder of the archive root or a reserved folder of the ingest folder.

## Current state

`DestinationCheck.swift` has `DestinationProblem`, `reservedFolderNames`, and a stub `check`. Keep the names, the signature and the doc comments. Add `private static` helpers.

## Changes

1. `private static func resolved(_ url: URL) -> URL`: take `url.standardizedFileURL`. Walk up its parents until `FileManager.default.fileExists(atPath:)` is true for one. Resolve that one with `resolvingSymlinksInPath()`, then append the missing path components again, in order.
2. `private static func components(_ url: URL) -> [String]`: `url.pathComponents` with each one lowercased. Two paths are the same when their components are equal. A path is inside a folder when its components start with all the components of the folder. (The Mac volume ignores case.)
3. `check`, in this order:
    1. `let name = destination.lastPathComponent`. When `name` starts with `.`, or `destination.pathExtension.lowercased() != "pdf"`, return `.outsideAllowedFolders`.
    2. `var info = stat()`. When `lstat(destination.path, &info) == 0`, return `.exists`. (`lstat` does not follow a link, so a link with a missing target also exists.)
    3. `let folder = resolved(destination.deletingLastPathComponent())`.
    4. When `folder` is the same as, or inside, `resolved(other)` for one of `otherProfileFolders`, return `.otherProfile`.
    5. `let parent = folder.deletingLastPathComponent()` and `let folderName = folder.lastPathComponent.lowercased()`.
    6. Return nil when `parent` is the same as `resolved(archiveRoot)` and `folderName` equals one of `categoryNames`, lowercased.
    7. Return nil when `parent` is the same as `resolved(ingestFolder)` and `folderName` equals one of `reservedFolderNames`, lowercased.
    8. Return `.outsideAllowedFolders`.

## Example

`Archive/Banks/../../Elsewhere/new.pdf` resolves to `Elsewhere`, and gives `.outsideAllowedFolders`. `Archive/Linked/new.pdf`, where `Linked` is a link to a folder of another profile, gives `.otherProfile`.

## Done when

The four tests in `DestinationCheckTests` pass, and no test that passed before fails.
