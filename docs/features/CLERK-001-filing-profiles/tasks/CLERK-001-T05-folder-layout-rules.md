# CLERK-001-T05: Folder rule between profiles

`FolderLayout.check` returns the broken rule and the other profile for each blocked pair, after it ignores case and the Data volume firmlink. `SettingsStore` refuses each blocked save.

**Status:** Done
**Subtasks:** [SUB1](CLERK-001-T05-SUB1-archive-root-rule.md) (replaced by SUB2), [SUB2](CLERK-001-T05-SUB2-archive-root-in-comparison.md)
**Feature:** [CLERK-001-FEATURE.md](../CLERK-001-FEATURE.md)
**Type:** feature
**Covers:** CLERK-001-R09, CLERK-001-R11, CLERK-001-R36, CLERK-001-S03
**Automates:** CLERK-001-Q07, CLERK-001-Q08, CLERK-001-S03
**Depends on:** CLERK-001-T03
**Estimate:** 60 min
**Tier:** t3. The task covers the `[security]` requirement CLERK-001-R36. It adds no permission check, secret, or lock, so row 1 does not apply.
**Patterns:** None. The task changes no screen.
**Invariants:** (1) For two profiles with different IDs, `FolderLayout.check(b, against: [a])` is empty only when `FolderLayout.check(a, against: [b])` is empty. (2) A profile never blocks itself: `check` skips each profile in `others` with the same `profileID`. (3) The result depends only on `comparisonComponents` of the 4 paths, so a change of case or the prefix `/System/Volumes/Data` never changes the result. (4) `check` gives at most one block for each profile in `others`. (5) When `addProfile` or `chooseFolder` throws `.folderLayoutBlocked`, `settings.json` and `SettingsStore.profiles` do not change.
**Ready check:** reviewer-t3, 2026-12-20. Design check: reviewer, 2026-12-20.

## Goal

A pure function decides the folder rule of CLERK-001-R36 from the stored folder paths. `SettingsStore.addProfile` and `SettingsStore.chooseFolder` call the function, and refuse a blocked save with the rule and the other profile.

## Requirements

**CLERK-001-R09** The app must accept an ingest folder and an archive root of one profile that are separate, nested, or the same folder.

- Example: ingest folder `PDFs`, archive root `PDFs`. The app saves the profile.

**CLERK-001-R11** When the app blocks a save, the app must show the rule and name the other profile.

- Example: "The archive root is inside the archive root of Personal. Choose another folder."

**CLERK-001-R36** [security] If a folder of a profile meets one of these conditions, then the app must not save the profile:

- The ingest folder is the ingest folder of another profile.
- The archive root is the archive root of another profile.
- A folder is the archive root of another profile with separate folders, or is inside that archive root. The same applies with the two profiles changed.

The app compares the folder paths after it resolves symbolic links and firmlinks, ignoring case.
**Why:** Spec section 4.3, items 5 to 7. The app files each PDF with one profile, and a profile must not take PDFs from the output of another profile.

- Example: profile A has archive root `PDFs/Archive`. Profile B with ingest folder `PDFs/Archive/Banks` does not save.

A change of a folder of an existing profile is a save, so CLERK-001-R36 applies to it too.

**CLERK-001-S03** (security case) Folder layout bypass with a symbolic link. Profile A has the archive root `~/ClerkTest/A/Out`. A symbolic link `~/ClerkTest/B-Out` points to `~/ClerkTest/A/Out/Banks`. Profile B with `~/ClerkTest/B-Out` as its archive root is blocked. Profile B with `~/ClerkTest/a/out` is blocked.

A profile with separate folders has an ingest folder and an archive root that are not the same folder. A shared-root profile has the same folder for both. It is not a profile with separate folders, so a folder inside a shared root is allowed.

## Current state

- `ClerkKit/Sources/ClerkModel/Profile.swift` (added by CLERK-001-T02): `Profile` with `ingestFolderPath` and `archiveRootPath`. Do not change this file.
- `ClerkKit/Sources/ClerkStorage/FolderBookmarks.swift` (added by CLERK-001-T03): `FolderBookmarks.folderRef(for:)` returns a `FolderRef` whose `path` is the `realpath(3)` form of the folder. So each path that `SettingsStore` saves has no symbolic link in it. `ProfileFolder` names the 2 folders. Do not change this file.
- `ClerkKit/Sources/ClerkStorage/SettingsStore.swift` (added by CLERK-001-T02): `addProfile(_:)` with steps 1 to 4, and `chooseFolder(id:folder:url:using:)` (CLERK-001-T03). The case `folderLayoutBlocked([FolderLayoutBlock])` of `SettingsStoreError`. Commit `2eaec84` added the calls of `FolderLayout.check` in `addProfile` and `chooseFolder`. They agree with this task. Keep them.
- `ClerkKit/Sources/ClerkModel/FolderLayout.swift` (commit `2eaec84` on branch `clerk-001-t05-folder-layout`): the code of the Blocked rows of the retired Folder layout table. Test 2 of `check` compares the archive parts. CLERK-001-R36 item 2 compares the archive roots, also of a shared-root profile. The other tests, the messages, and the `SettingsStore` calls agree with CLERK-001-R36. The doc comments name the retired table.
- `ClerkKit/Tests/ClerkStorageTests/FolderLayoutTests.swift`: the acceptance tests of this task. The last row of the shared-root table of **Data and examples** now expects `archiveSameAsArchive`, false. That row fails against commit `2eaec84`.
- `ClerkKit/Tests/ClerkStorageTests/SettingsStoreTests.swift` defines `TemporaryContainer`. `ClerkKit/Tests/ClerkStorageTests/FolderBookmarkTests.swift` defines `makeFolder` and `canonicalPath`. The new test file uses them.

## Changes

- `ClerkKit/Sources/ClerkModel/FolderLayout.swift` (the code of commit `2eaec84`): keep the code, each name, access level, and signature. Change only test 2 of `check`, below, and the doc comments in the next item. The file has no I/O and imports only `Foundation`. [src: docs/project/architecture.md]
- The doc comments: `FolderLayoutRule` gets `One way to break the folder rule between profiles (CLERK-001-R36).` `FolderLayoutBlock` gets `A save that the folder rule blocks, with the other profile.` Its `rule` gets `The broken rule.` `FolderLayout` gets `The folder rule between profiles (CLERK-001-R36). No I/O.` `comparisonFolders` gets `Only a profile with separate folders has an archive part. Test 2 compares the archive roots.` [src: CLERK-001-R36]
- `CHANGELOG.md`: change the line of `2eaec84` to `- Refuse a profile that shares an ingest folder or an archive root with another profile, or takes PDFs from the archive root of another profile.` [src: CLERK-001-R36]
- `enum FolderLayoutRule: String`: the 4 ways to break CLERK-001-R36, `ingestSameAsIngest`, `ingestInsideArchive`, `archiveSameAsArchive`, and `archiveInsideArchive`. [src: CLERK-001-R36]
- `struct FolderLayoutBlock: Equatable, Sendable`: `rule`, `isReversed`, `otherProfileID`, `otherProfileName`. `isReversed` is true when the rule applies with A and B changed. [src: CLERK-001-R11]
- `FolderLayout.comparisonComponents(_ path: String) -> [String]`: the key for each path compare. In this order: [src: CLERK-001-R36]
    1. If the path starts with `/System/Volumes/Data/`, remove the first 20 characters, `/System/Volumes/Data`. This is the firmlink of the Data volume. `realpath(3)` does not remove it. [src: CLERK-001-R36]
    2. Apply `precomposedStringWithCanonicalMapping`, then `lowercased()`. APFS ignores case and Unicode normalization. [src: CLERK-001-R36, new]
    3. Split on `/`, and drop each empty component. Example: `/System/Volumes/Data/Users/Test/A/` gives `["users", "test", "a"]`. [src: new]
- Two helpers, each a `private static` function, on component arrays: `isSame(_:_:)` is true when the arrays are equal. `isSameOrInside(_ inner:, _ outer:)` is true when `inner.starts(with: outer)`. Never compare raw strings: `/r/ab` is not inside `/r/a`. [src: CLERK-001-R36, new]
- The archive part of a profile: `nil` when `isSame(ingest, archive)`, which is a shared-root profile. Otherwise, the archive root components. Only a profile with separate folders has an archive part. [src: CLERK-001-R36]
- `FolderLayout.check(_ profile: Profile, against others: [Profile]) -> [FolderLayoutBlock]`. B is `profile`. For each A in `others`, in order, skip A when `A.profileID == B.profileID`. Else apply the 6 tests below in order. The first test that is true gives the one block for A. When no test is true, A gives no block. [src: CLERK-001-R36, CLERK-001-R09]
    1. `isSame(B ingest, A ingest)`: `.ingestSameAsIngest`, `isReversed` false. [src: CLERK-001-R36]
    2. `isSame(B archive root, A archive root)`, also for a shared-root profile: `.archiveSameAsArchive`, false. [src: CLERK-001-R36]
    3. The archive part of A exists, and `isSameOrInside(B ingest, A archive part)`: `.ingestInsideArchive`, false. [src: CLERK-001-R36]
    4. Both archive parts exist, and B archive part is inside A archive part, not the same: `.archiveInsideArchive`, false. [src: CLERK-001-R36]
    5. The archive part of B exists, and `isSameOrInside(A ingest, B archive part)`: `.ingestInsideArchive`, true. [src: CLERK-001-R36]
    6. Both archive parts exist, and A archive part is inside B archive part, not the same: `.archiveInsideArchive`, true. [src: CLERK-001-R36]
- Tests 3 and 5 also block a folder that is the same as the archive root of the other profile. An ingest folder inside another ingest folder, and an archive root inside another ingest folder, need no code: no test is true for them. [src: CLERK-001-R36]
- `FolderLayoutBlock.message`: the exact texts below, with `<name>` the `otherProfileName`. [src: CLERK-001-R11]

| `rule` | `isReversed` | `message` |
| --- | --- | --- |
| `ingestSameAsIngest` | false | `The ingest folder is the same folder as the ingest folder of <name>. Choose another folder.` |
| `ingestInsideArchive` | false | `The ingest folder is inside the archive root of <name>. Choose another folder.` |
| `ingestInsideArchive` | true | `The archive root contains the ingest folder of <name>. Choose another folder.` |
| `archiveSameAsArchive` | false | `The archive root is the same folder as the archive root of <name>. Choose another folder.` |
| `archiveInsideArchive` | false | `The archive root is inside the archive root of <name>. Choose another folder.` |
| `archiveInsideArchive` | true | `The archive root contains the archive root of <name>. Choose another folder.` |

- `ingestSameAsIngest` and `archiveSameAsArchive` with `isReversed` true never occur. Give them the texts of false. [src: new]
- `ClerkKit/Sources/ClerkStorage/SettingsStore.swift`: [src: CLERK-001-R36]
    - `addProfile(_:)`: add step 3b after step 3 and before step 4. Call `FolderLayout.check(profile, against: profiles)`. When the result is not empty, throw `.folderLayoutBlocked(result)`. Do not write. [src: CLERK-001-R36]
    - `chooseFolder(id:folder:url:using:)`: after `setFolderRef` and before `saveIfChanged`, call `FolderLayout.check(updated[index], against: profiles)`. When the result is not empty, throw `.folderLayoutBlocked(result)`. Do not write. [src: CLERK-001-R36]
    - The check uses the saved paths of the other profiles, as they are in `profiles` at the time of the call. [src: CLERK-001-Q08]
    - Do not change the other steps, their order, or a signature. [src: CLERK-001-T03]
- Symbolic links: the path of each `FolderRef` is already the `realpath(3)` form (CLERK-001-T03). `FolderLayout` does not read the file system. [src: CLERK-001-R36, CLERK-001-S03]

## Data and examples

Profile A: ingest `/Users/test/ClerkTest/A/In`, archive root `/Users/test/ClerkTest/A/Out`. `<r>` is `/Users/test/ClerkTest`.

| B ingest folder | B archive root | Result |
| --- | --- | --- |
| `<r>/A/In` | `<r>/B/Out` | `ingestSameAsIngest`, false |
| `<r>/A/In/B-In` | `<r>/B/Out` | No block |
| `<r>/A/Out/B-In` | `<r>/B/Out` | `ingestInsideArchive`, false |
| `<r>/A/Out` | `<r>/B/Out` | `ingestInsideArchive`, false |
| `<r>/B/In` | `<r>/A/Out` | `archiveSameAsArchive`, false |
| `<r>/B/In` | `<r>/A/Out/Banks` | `archiveInsideArchive`, false |
| `<r>/B/In` | `<r>/A/In/B-Out` | No block |
| `<r>/B/In` | `<r>` | `ingestInsideArchive`, true |
| `<r>/B/In` | `<r>/A/In` | `ingestInsideArchive`, true |
| `<r>/A` | `<r>/B/Out` | No block |
| `/users/TEST/clerktest/a/in` | `<r>/B/Out` | `ingestSameAsIngest`, false |
| `/System/Volumes/Data<r>/A/Out/X` | `<r>/B/Out` | `ingestInsideArchive`, false |
| `<r>/A/Outbox` | `<r>/A/Inbox` | No block |

Shared-root profile S: ingest and archive root `<r>/S`.

| B ingest folder | B archive root | Result |
| --- | --- | --- |
| `<r>/B/In` | `<r>/S/Out` | No block |
| `<r>/S/X` | `<r>/S/X` | No block |
| `<r>/S` | `<r>/S` | `ingestSameAsIngest`, false |
| `<r>/B/In` | `<r>/S` | `archiveSameAsArchive`, false |

## Errors

- A blocked save: `.folderLayoutBlocked([FolderLayoutBlock])`, with one block for each blocking profile, in file order. `settings.json` and `profiles` do not change. CLERK-001-T09 shows the `message` of each block. [src: CLERK-001-R36, CLERK-001-R11]
- The existing errors of `addProfile` and `chooseFolder` keep their order. Missing fields, a name error, a link error, and a bookmark error come before the layout check. A write error comes after it. [src: CLERK-001-T02, CLERK-001-T03]

## Controls

**Access:** None. The task adds no role and no permission check. Only `SettingsStore` saves profiles, as before.
**Input:** The 4 folder paths are compared only as `comparisonComponents`. Case, Unicode normalization, a trailing `/`, and the prefix `/System/Volumes/Data` do not change the result. A path through a symbolic link is refused when its `realpath(3)` form is blocked, because `FolderRef.path` is that form. [src: CLERK-001-R36, CLERK-001-S03]
**Output:** None. The code returns values to Swift callers. `message` holds the other profile name as given. CLERK-001-T09 shows it.
**Data:** The paths are Personal. The code writes no log line, and stores nothing new. [src: docs/features/CLERK-001-filing-profiles/CLERK-001-FEATURE.md]
**Limits:** `check` makes at most 6 compares for each other profile, and reads no file. [src: new]

## Acceptance tests

**Test file:** `ClerkKit/Tests/ClerkStorageTests/FolderLayoutTests.swift`
**Run:** `swift test --package-path ClerkKit --filter FolderLayoutTests`

Tests 1 and 2 call `FolderLayout.check` with path strings and empty bookmark data. Tests 3 and 4 use real folders in a new temporary container on the case-insensitive volume of the temporary folder. The symbolic link is `Folders/Link` to `Folders/A`. A bookmark of the link itself does not resolve, so the tests select `Folders/Link/Out/Banks`.

1. `eachFolderLayoutRowGivesItsResult`
    - Kind: example
    - Given: profile A and profile S of **Data and examples**, each with a new UUID.
    - When: `check` runs for each row of the two tables of **Data and examples**, with B as a new profile with the row paths.
    - Then: each result is the block of the row, with the ID and name of A or S, or `[]`.
    - Then: B with ingest `<r>/S` and archive `<r>/A/Out/Banks`, against `[A, C, S, B]`, gives `[archiveInsideArchive false for A, ingestSameAsIngest false for S]`. C has `<r>/C/In` and `<r>/C/Out`.
    - Then: each of the 6 `message` rows gives its exact text with the name `Personal`.
2. `layoutCheckIsSymmetricAndIgnoresCaseAndFirmlinks`
    - Kind: property
    - Given: the paths `/r/a`, `/r/a/b`, `/r/a/b/c`, `/r/ab`, `/r/d`. One profile for each of the 25 pairs of ingest folder and archive root.
    - When: `check` runs for each profile against itself, and for each of the 600 ordered pairs of different profiles.
    - Then: rule: each profile against itself gives `[]`.
    - Then: rule: each result has 0 or 1 block, with the ID and name of A. B against A is empty only when A against B is empty.
    - Then: rule: B with uppercase paths, and the prefix `/System/Volumes/Data` on its ingest folder, gives the same result.
    - Then: rule: the same ingest folder gives `ingestSameAsIngest` first. A pair with no folder the same as or inside a folder of the other gives `[]`.
    - Then: `comparisonComponents("/System/Volumes/Data/Users/Test/A/")` is `["users", "test", "a"]`. A decomposed `e` and U+0301 gives `caf\u{e9}`.
3. `blockedLayoutSavesNothingAndNamesTheOtherProfile`
    - Kind: property
    - Automates: CLERK-001-Q07, CLERK-001-Q08 steps 1 and 2, CLERK-001-S03
    - Given: the saved profile A with `Folders/A/In` and `Folders/A/Out`. Five drafts named "B": (`Folders/A/In`, `Folders/B/Out`), (`folders/a/in`, `Folders/B/Out`), (`Folders/B/In`, `Folders/Link/Out/Banks`), (`Folders/B/In`, `folders/a/out`), (`Folders/A/Out/Banks`, `Folders/B/Out`).
    - When: `addProfile` runs for each draft. Then it runs for B with `Folders/A/In/B-In` and `Folders/B/Out`, and for 3 profiles with separate, nested, and same folders.
    - Then: the drafts throw `.folderLayoutBlocked` with one block for A: `ingestSameAsIngest`, `ingestSameAsIngest`, `archiveInsideArchive`, `archiveSameAsArchive`, `ingestInsideArchive`. Each has `isReversed` false.
    - Then: rule: after each refused draft, `profiles` is `[A]` and the bytes of `settings.json` do not change.
    - Then: the allowed profiles save. The names are `["A", "B", "Q7-separate", "Q7-nested", "Q7-same"]`, and `SettingsReader` reads 5 profiles.
4. `changedFolderPassesTheLayoutCheckBeforeSave`
    - Kind: property
    - Automates: CLERK-001-Q08 step 4
    - Given: saved profiles A (`Folders/A/In`, `Folders/A/Out`) and B (`Folders/B/In`, `Folders/B/Out`).
    - When: `chooseFolder` for B runs with: archive `Folders/A/Out/Banks`, ingest `Folders/A/In`, ingest `Folders/Link/Out/Banks`, archive `folders/a/out`. Then A gets archive `Folders/A/In/Out2`. Then B gets archive `Folders/A/Out`.
    - Then: the 4 refused calls throw one block for A: `archiveInsideArchive`, `ingestSameAsIngest`, `ingestInsideArchive`, `archiveSameAsArchive`, each with `isReversed` false.
    - Then: rule: after each refused call, `profiles` is `[A, B]` and the bytes of `settings.json` do not change.
    - Then: the last 2 calls save. The archive root paths are the `realpath` of `Folders/A/In/Out2` and `Folders/A/Out`. `SettingsReader` gives the 2 new profiles.

## Keep working

- `ClerkKit/Tests/ClerkStorageTests/SettingsStoreTests.swift`, `ClerkKit/Tests/ClerkStorageTests/FolderBookmarkTests.swift`, and `ClerkKit/Tests/ClerkStorageTests/LinkedSettingsTests.swift`: all tests pass, with no change to the files.
- `ClerkKit/Tests/ClerkModelTests/ProfileNameTests.swift`: all tests pass, with no change to the file.
- `SettingsStore.addProfile(_:)` and `SettingsStore.chooseFolder(id:folder:url:using:)` keep their signatures.

## Not in this task

- The access check before each PDF. Done in CLERK-001-T04, in milestone 2.
- The Settings screen that shows `message`, and the folder picker. Done in CLERK-001-T09.
- Intake scans of A that skip the folders of a nested profile B. Done in the CLERK-004 tasks.

## Questions

None.

## Work log

Add a row when a session ends before the task is done, and when an approach fails. The next session reads this log first, so that it does not try a failed approach again.

| Date | What was tried | Result | Next step |
| --- | --- | --- | --- |
| 2026-12-20 | Task author: `FolderBookmarks.folderRef(for:)` on a symbolic link to a folder. | `.bookmarkFailed`, "The file couldn't be opened." The folder picker gives the target folder, not the link. | The tests select a folder through a linked parent folder, `Folders/Link/Out/Banks`. |
| 2026-12-20 | Coordinator: the feature retired CLERK-001-R10, R22, and R33, and added CLERK-001-R36. | The task covers CLERK-001-R36. One row of test 1 changed. | Change test 2 of `check`, and the doc comments that name the Folder layout table. |
