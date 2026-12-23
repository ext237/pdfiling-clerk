# CLERK-004-T08-SUB1: File steps

**Status:** Ready
**Parent:** [CLERK-004-T08](CLERK-004-T08-staged-move.md)
**Files:** `ClerkKit/Sources/ClerkEngine/FileSteps.swift`
**Tests:** `fingerprintAndPageCount`, `publishNeverOverwrites`, `syncToDiskWorksForFilesAndFolders`

## Goal

`FileSteps` has four small file steps: a SHA-256 fingerprint, a page count, a publish with no overwrite, and a sync to disk.

## Current state

`FileSteps.swift` has `FileStepError` and stubs of the four functions. Keep the names, the signatures and the doc comments. Add `import CryptoKit`.

## Changes

1. `sha256(of:)`: open with `FileHandle(forReadingFrom:)` (return nil when it throws). Read chunks of 1,048,576 bytes with `try handle.read(upToCount:)` until it gives nil or empty data, and feed each one to a `SHA256()` hasher. Close the handle. Return `digest.map { String(format: "%02x", $0) }.joined()`. Any thrown error returns nil.
2. `pageCount(of:)`: `guard let document = PDFDocument(url: url), !document.isLocked else { return nil }`. Return `document.pageCount`.
3. `publish(_:in:name:)`: for `suffix` in `1...9999`:
    1. `guard let file = name(suffix) else { throw FileStepError(code: EEXIST) }`.
    2. `let target = folder.appendingPathComponent(file)`.
    3. `if renamex_np(staged.path, target.path, UInt32(RENAME_EXCL)) == 0 { return target }`.
    4. Save `errno`. When it is `EEXIST`, try the next suffix. Otherwise throw `FileStepError(code: saved)`.
    After the loop, throw `FileStepError(code: EEXIST)`.
4. `syncToDisk(_:)`: `let descriptor = open(url.path, O_RDONLY | O_CLOEXEC)`. When it is `< 0`, throw `FileStepError(code: errno)`. `defer { close(descriptor) }`. When `fcntl(descriptor, F_FULLFSYNC) == -1` and `fsync(descriptor) == -1`, throw `FileStepError(code: errno)`.

## Done when

The three tests in `FileStepsTests` pass, and no test that passed before fails.
