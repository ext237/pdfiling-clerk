# CLERK-005-T03: Refresh

**Status:** Split
**Feature:** [CLERK-005](../CLERK-005-FEATURE.md)
**Covers:** CLERK-005-R02, CLERK-005-R04, CLERK-005-R05, CLERK-005-R22, CLERK-005-R23, CLERK-005-R24
**Files:** `ClerkKit/Sources/ClerkIndex/IndexRefresh.swift`
**Tests:** `IndexRefreshTests`

## Goal

A refresh records the added, moved, changed, and deleted PDFs of the category folders of one archive.

## Current state

- `IndexRefresh.swift` has `RefreshSummary` and two stub functions that return nil. Keep the names, the signatures, and the doc comments. Add `private` helpers, each at most 40 lines.
- `ArchiveIndex` works: `upsert`, `entry(profileID:path:)`, `entries(profileID:)`, `move(profileID:from:to:)`, `remove(profileID:path:)`, `setPageTexts(_:profileID:path:)`.
- `PDFFacts.read(url) -> PDFFacts` gives `pageCount`, `keywords`, and `appData: ClerkAppData?` (`originalFingerprint`, `originalByteSize`, `filingData`). `PDFFacts.sha256(of:) -> String?`.

## Changes

`pdfsOnDisk(archiveRoot:skipping:)`:

1. Read the top-level items of `archiveRoot` with `FileManager.default.contentsOfDirectory(at:includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])`. When it throws, return nil.
2. Keep each item that is a folder, whose name is not in `reservedFolderNames`, and whose `standardizedFileURL.resolvingSymlinksInPath().path` is not the path of a URL in `skipping` (compare the same way).
3. For each kept folder `name`, walk `FileManager.default.enumerator(atPath: folder.path)`. Each value is a path relative to the folder. Skip it when a path component starts with `.`; for a folder, call `enumerator.skipDescendants()`. Keep it when `(relative as NSString).pathExtension.lowercased() == "pdf"` and it is a file (`fileExists(atPath:isDirectory:)`).
4. The key is `name + "/" + relative`; the value is `folder.appendingPathComponent(relative)`.
5. A skipped folder in `skipping` can also be deeper. Skip a relative path whose full URL path, made the same way, starts with a skipped path plus `/`.

`refresh(_:profileID:archiveRoot:skipping:)`:

1. `guard let onDisk = pdfsOnDisk(...) else { return nil }`. Let `known = try index.entries(profileID:)`, as a dictionary by `archivePath`. Let `summary = RefreshSummary()`.
2. For each `(path, url)` of `onDisk`, read `size` (`.fileSizeKey` as `Int64`) and `modified` (`.contentModificationDateKey`, `timeIntervalSince1970`); skip the file when they cannot be read.
   - When `known[path]` exists with the same `byteSize` and `modifiedAt`: nothing changes.
   - When it exists and differs: `fingerprint = PDFFacts.sha256(of: url)` (skip when nil). Same fingerprint as `currentFingerprint`: upsert the entry with the new size and date. Else: `facts = PDFFacts.read(url)`, upsert the entry with the new size, date, fingerprint, `pageCount`, and `keywords` (keep the other fields), call `setPageTexts(nil, ...)`, and add 1 to `changed`.
   - When `known[path]` is nil: put `(path, url, size, modified)` in a list `newFiles`.
3. Let `gone` be the entries of `known` whose path is not a key of `onDisk`.
4. For each of `newFiles`: `fingerprint = PDFFacts.sha256(of: url)` (skip when nil). When an entry of `gone` has that `currentFingerprint`: `index.move(profileID:from: old.archivePath, to: path)`, upsert it with the new path, size, and date, take it out of `gone`, and add 1 to `moved`. Else: `facts = PDFFacts.read(url)` and upsert a new `IndexEntry` with the path, size, date, fingerprint, `originalFingerprint` and `originalByteSize` from `facts.appData`, `pageCount` and `keywords` from `facts`, `tagsWritten: facts.appData != nil`, and `filingData: facts.appData?.filingData`; add 1 to `added`.
5. For each entry left in `gone`: `index.remove(profileID:path:)`, and add 1 to `removed`.
6. Return `summary`.

The lint fails on a force unwrap (`!`) and on a name shorter than 3 characters, such as `i`.

## Done when

The tests in `IndexRefreshTests` pass, and no test that passed before fails.
