# CLERK-005-T03-SUB2: Refresh the entries

**Status:** Ready
**Feature:** [CLERK-005](../CLERK-005-FEATURE.md)
**Parent:** [CLERK-005-T03](CLERK-005-T03-refresh.md)
**Covers:** CLERK-005-R04, CLERK-005-R05, CLERK-005-R08, CLERK-005-R22, CLERK-005-R23, CLERK-005-R24
**Files:** `ClerkKit/Sources/ClerkIndex/IndexRefresh.swift`
**Tests:** `IndexRefreshTests`

## Goal

`refresh` records the added, moved, changed, and deleted PDFs of one archive in the index.

## Current state

- `IndexRefresh.swift` has `RefreshSummary`, `DiskFile`, and `IndexRefresh`. `pdfsOnDisk(archiveRoot:skipping:)` works. `refresh` is a stub that returns nil. Change only `refresh`, and add `private static` helpers, each at most 40 lines.
- `DiskFile.read(path:url:) -> DiskFile?` gives `path`, `url`, `size: Int64`, and `modified: Double`.
- `ArchiveIndex`: `entries(profileID:)`, `upsert(_:)`, `move(profileID:from:to:)`, `remove(profileID:path:)`, `setPageTexts(_:profileID:path:)`.
- `PDFFacts.read(url)` gives `pageCount`, `keywords`, and `appData: ClerkAppData?`. `PDFFacts.sha256(of:) -> String?`.
- `IndexEntry` is a struct with `var` fields. Change a copy (`var updated = entry`) instead of calling the init again.

## Changes

`refresh`:

1. `guard let onDisk = pdfsOnDisk(archiveRoot: archiveRoot, skipping: skipping) else { return nil }`.
2. `var known: [String: IndexEntry] = [:]`; fill it from `try index.entries(profileID: profileID)` by `archivePath`. `var summary = RefreshSummary()`. `var newFiles: [DiskFile] = []`.
3. For each `(path, url)` of `onDisk`: `guard let file = DiskFile.read(path: path, url: url) else { continue }`. When `known[path]` is an entry, call `try updateKnown(entry, file, index, &summary)`. Else append `file` to `newFiles`.
4. `var gone = known.filter { onDisk[$0.key] == nil }`.
5. For each `file` of `newFiles`, call `try addOrMove(file, profileID, index, &gone, &summary)`.
6. For each entry of `gone.values`: `try index.remove(profileID: profileID, path: entry.archivePath)`; `summary.removed += 1`.
7. Return `summary`.

`private static func updateKnown(_ entry: IndexEntry, _ file: DiskFile, _ index: ArchiveIndex, _ summary: inout RefreshSummary) throws`:

1. When `entry.byteSize == file.size && entry.modifiedAt == file.modified`, return.
2. `guard let fingerprint = PDFFacts.sha256(of: file.url) else { return }`. `var updated = entry`; set `byteSize = file.size` and `modifiedAt = file.modified`.
3. When `fingerprint == entry.currentFingerprint`: `try index.upsert(updated)`, and return. This is not a change.
4. Else: `let facts = PDFFacts.read(file.url)`; set `updated.currentFingerprint = fingerprint`, `updated.pageCount = facts.pageCount`, `updated.keywords = facts.keywords`. Keep every other field, also `filingData`. `try index.upsert(updated)`; `try index.setPageTexts(nil, profileID: entry.profileID, path: entry.archivePath)`; `summary.changed += 1`.

`private static func addOrMove(_ file: DiskFile, _ profileID: UUID, _ index: ArchiveIndex, _ gone: inout [String: IndexEntry], _ summary: inout RefreshSummary) throws`:

1. `guard let fingerprint = PDFFacts.sha256(of: file.url) else { return }`.
2. When `if let match = gone.first(where: { $0.value.currentFingerprint == fingerprint })`, let `oldPath = match.key` and `old = match.value`: `try index.move(profileID: profileID, from: oldPath, to: file.path)`; `var updated = old`; set `archivePath = file.path`, `byteSize = file.size`, `modifiedAt = file.modified`; `try index.upsert(updated)`; `gone[oldPath] = nil`; `summary.moved += 1`; return.
3. Else: `let facts = PDFFacts.read(file.url)`; `try index.upsert(IndexEntry(profileID: profileID, archivePath: file.path, byteSize: file.size, modifiedAt: file.modified, currentFingerprint: fingerprint, originalFingerprint: facts.appData?.originalFingerprint, originalByteSize: facts.appData?.originalByteSize, pageCount: facts.pageCount, keywords: facts.keywords, tagsWritten: facts.appData != nil, filingData: facts.appData?.filingData))`; `summary.added += 1`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `IndexRefreshTests` pass, and no test that passed before fails.
