# CLERK-015-T13: Package fingerprint

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R11
**Files:** `ClerkKit/Sources/ClerkEngine/FileSteps.swift`
**Tests:** `PackageFingerprintTests`, `FileStepsTests`

## Goal

`FileSteps.sha256(of:)` also gives a fingerprint for a document that macOS keeps as a folder, such as `.rtfd`.

## Current state

`sha256(of:)` reads one file in 1 MB chunks into a `SHA256` hasher and returns 64 hex digits. Keep its name, signature and doc comment; add one sentence to the doc comment: "For a folder, the fingerprint covers the path and bytes of each file inside it." Add private helpers in the same file.

## Changes

1. Move the chunk loop into `private static func add(fileAt url: URL, to hasher: inout SHA256) -> Bool`: open the `FileHandle`, update the hasher chunk by chunk, close the handle, and return false when the file cannot be opened or read.
2. In `sha256(of:)`: `var hasher = SHA256()`. When `(try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true`, call `add(folderAt:to:)` (step 3); otherwise call `add(fileAt:to:)`. Return nil when it returns false. Then turn `hasher.finalize()` into hex as now.
3. `private static func add(folderAt folder: URL, to hasher: inout SHA256) -> Bool`:
   - List every file with `FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.isRegularFileKey])`; keep the URLs whose `isRegularFileKey` value is true.
   - For each, its path inside the folder: `String(file.standardizedFileURL.path.dropFirst(folder.standardizedFileURL.path.count + 1))`.
   - Sort the files by that path. For each, in order: `hasher.update(data: Data(path.utf8))`, then `hasher.update(data: Data([0]))`, then `add(fileAt:to:)`; return false when that fails.
   - Return true.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `PackageFingerprintTests` and `FileStepsTests` tests pass, and no test that passed before fails.
