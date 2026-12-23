# CLERK-007-T08: Folder actions

**Status:** Ready
**Feature:** [CLERK-007](../CLERK-007-FEATURE.md)
**Covers:** CLERK-007-R15, CLERK-007-R16, CLERK-007-R17, CLERK-007-R25, CLERK-007-R32, CLERK-007-R33
**Files:** `ClerkKit/Sources/ClerkEngine/FolderActions.swift`
**Tests:** `addMakesTheFolderAndAddsACheckedUserCategory`, `addRefusesABadNameOrANameInUseAndMakesNoFolder`, `renameRenamesTheFolderInEachArchiveRootThatHasIt`, `renameRefusesAnExistingFolderOrNameAndMovesNothing`, `removeTrashesAnEmptyFolderAndRefusesAFolderWithFiles`, `removingANameWithNoFolderOnlyDropsIt`

## Goal

`FolderActions` adds, renames and removes a folder name together with its folder.

## Current state

- `FolderActions.swift` has `FolderActionError` and three stub functions. Keep the names, the signatures and the doc comments. Add `private` helpers, each at most 40 lines. Each function `throw`s a `FolderActionError` value.
- `CategoryName.check(_:in:) -> CategoryNameCheck` works. Its cases: `.existing(FilingCategory)`, `.notAllowed(FilingCategory)`, `.new(String)` (the trimmed name), `.refused(CategoryNameProblem)`.

## Changes

`add`:

1. Switch on `CategoryName.check(name, in: list)`: `.existing(let other)` and `.notAllowed(let other)` throw `.nameInUse(other.name)`; `.refused(let problem)` throws `.refused(problem)`; `.new(let clean)` goes on with `clean`.
2. `do { try FileManager.default.createDirectory(at: archiveRoot.appendingPathComponent(clean, isDirectory: true), withIntermediateDirectories: false) } catch { throw FolderActionError.fileStepFailed(error.localizedDescription) }`.
3. Return `list + [FilingCategory(id: makeID(), profileID: profileID, name: clean, checked: true, removed: false, source: .user)]`.

`rename`:

1. `guard let old = list.first(where: { $0.id == id }) else { return list }`.
2. Switch on `CategoryName.check(newName, in: list.filter { $0.id != id })` as in `add` step 1, giving `clean`.
3. Let `caseOnly = old.name.lowercased() == clean.lowercased()`. Let `roots` be the URLs of `archiveRoots` where `FileManager.default.fileExists(atPath: root.appendingPathComponent(old.name).path)`.
4. When `caseOnly` is false and a URL of `roots` has a file at `root.appendingPathComponent(clean).path`, throw `.folderExists(clean)` before any move.
5. For each root, move `old.name` to `clean` with `FileManager.default.moveItem(at:to:)`. When `caseOnly` is true, move first to `".clerk-rename-" + UUID().uuidString`, then to `clean`. Keep a list of the roots done.
6. When a move throws: move each done root back from `clean` to `old.name` with `try?`, then throw `.fileStepFailed(error.localizedDescription)`.
7. Return `list` with the category of `id` given `name = clean`. Other fields do not change.

`remove`:

1. `guard let old = list.first(where: { $0.id == id }) else { return list }`. Let `folder = archiveRoot.appendingPathComponent(old.name, isDirectory: true)` and `rest = list.filter { $0.id != id }`.
2. When `FileManager.default.fileExists(atPath: folder.path)` is false, return `rest`.
3. `let contents = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []`. When `contents` is not empty, throw `.hasFiles(old.name)`.
4. `do { try trash(folder) } catch { throw FolderActionError.fileStepFailed(error.localizedDescription) }`. Return `rest`.

## Done when

The 6 tests in `FolderActionsTests` pass, and no test that passed before fails.
