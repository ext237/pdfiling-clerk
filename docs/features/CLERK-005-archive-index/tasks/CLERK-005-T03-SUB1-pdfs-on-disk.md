# CLERK-005-T03-SUB1: PDFs on disk

**Status:** Ready
**Feature:** [CLERK-005](../CLERK-005-FEATURE.md)
**Parent:** [CLERK-005-T03](CLERK-005-T03-refresh.md)
**Covers:** CLERK-005-R02
**Files:** `ClerkKit/Sources/ClerkIndex/IndexRefresh.swift`
**Tests:** `pdfsInCategoryFoldersAreFoundAndOthersAreNot`

## Goal

`pdfsOnDisk(archiveRoot:skipping:)` lists the PDFs in the category folders of an archive root.

## Current state

- `IndexRefresh.swift` has `RefreshSummary`, `DiskFile`, and in `IndexRefresh` two stub functions that return nil. Change only the body of `pdfsOnDisk`. Keep `refresh` as it is. Add `private static` helpers, each at most 40 lines.

## Changes

1. A private static `normalized(_ url: URL) -> String` returns `url.standardizedFileURL.resolvingSymlinksInPath().path`. Let `skipped = skipping.map(normalized)`.
2. A private static `isSkipped(_ url: URL, _ skipped: [String]) -> Bool`: let `path = normalized(url)`; true when a value of `skipped` equals `path`, or `path.hasPrefix(value + "/")`.
3. `guard let items = try? FileManager.default.contentsOfDirectory(at: archiveRoot, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) else { return nil }`.
4. For each `item`: keep it when `(try? item.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true`, `!reservedFolderNames.contains(item.lastPathComponent)`, and `!isSkipped(item, skipped)`.
5. For each kept folder, a private static `pdfs(in folder: URL, skipped: [String]) -> [String: URL]` walks `FileManager.default.enumerator(atPath: folder.path)`. Use `while let relative = enumerator.nextObject() as? String`. Let `url = folder.appendingPathComponent(relative)`. Let `isFolder` be from `var flag: ObjCBool = false; FileManager.default.fileExists(atPath: url.path, isDirectory: &flag)`, then `flag.boolValue`.
   - When a component of `relative.split(separator: "/")` starts with `.`, or `isSkipped(url, skipped)`: when `isFolder`, call `enumerator.skipDescendants()`; then `continue`.
   - When `!isFolder` and `(relative as NSString).pathExtension.lowercased() == "pdf"`: the key is `folder.lastPathComponent + "/" + relative`, the value is `url`.
6. Merge the dictionaries of each folder into one, and return it.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The test `pdfsInCategoryFoldersAreFoundAndOthersAreNot` passes, and no test that passed before fails.
