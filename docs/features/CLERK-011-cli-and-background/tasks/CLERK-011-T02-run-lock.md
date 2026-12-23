# CLERK-011-T02: Run lock

**Status:** Ready
**Feature:** [CLERK-011](../CLERK-011-FEATURE.md)
**Covers:** CLERK-011-R16, CLERK-011-R17, CLERK-011-R30
**Files:** `ClerkKit/Sources/ClerkStorage/RunLock.swift`
**Tests:** `secondRunIsRefusedWithTheHolder`, `releaseFreesTheLock`, `holderFileOfAStoppedRunAsksForRecovery`

## Goal

Only one run holds `run.lock` at a time. A second run gets the holder. A lock of a stopped process is free, and the next run learns that recovery must run.

## Current state

`RunLock.swift` has `RunLockHolder` (with its `CodingKeys`), `RunLockError`, and `RunLock` with `fileName`, `holderFileName`, `containerURL`, `descriptor` (-1 when not held), `init`, `deinit`, and stubs `acquire`, `release` and `currentHolder`. Keep the names, the signatures and the doc comments. Add `private` helpers.

## Changes

1. A private `static func encoder() -> JSONEncoder` with `dateEncodingStrategy = .iso8601` and `outputFormatting = [.sortedKeys]`, and a `decoder()` with `dateDecodingStrategy = .iso8601`.
2. `currentHolder(containerURL:)`: read `containerURL.appendingPathComponent(holderFileName)` and decode a `RunLockHolder`; nil when either step fails.
3. `acquire(holder:processID:now:)`:
    1. When `descriptor >= 0`, throw `.held(Self.currentHolder(containerURL: containerURL))`.
    2. `let lockDescriptor = open(<run.lock path>, O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0o600)`. When `lockDescriptor < 0`, throw `.cannotOpen(errno: errno)`.
    3. When `flock(lockDescriptor, LOCK_EX | LOCK_NB) != 0`: `close(lockDescriptor)`, and throw `.held(Self.currentHolder(containerURL: containerURL))`.
    4. `descriptor = lockDescriptor`.
    5. `let recovery = FileManager.default.fileExists(atPath: <holder file path>)`.
    6. Write `RunLockHolder(holder: holder, processID: processID, startedAt: now)` to the holder file with `encoder()` and `.atomic`. When the write throws, call `release()` and throw `.cannotOpen(errno: EIO)`.
    7. Return `recovery`.
4. `release()`: when `descriptor < 0`, return. Remove the holder file (`try?`). `flock(descriptor, LOCK_UN)`, `close(descriptor)`, and set `descriptor = -1`.


## Done when

The three tests in `RunLockTests` pass, and no test that passed before fails.
