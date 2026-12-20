# CLERK-001-T01: Scaffold and profile names

The `ClerkKit` package builds and tests with the Command Line Tools, and `ProfileName.validate` applies the profile name rules.

**Status:** Done
**Feature:** [CLERK-001-FEATURE.md](../CLERK-001-FEATURE.md)
**Type:** feature
**Covers:** CLERK-001-R03
**Automates:** CLERK-001-Q02
**Depends on:** None
**Estimate:** 45 min
**Tier:** t1. The task adds 2 source files, plus the given test file, gives each signature and each input with its output, and adds no package.
**Patterns:** None.
**Ready check:** Review agent, 2026-12-19. Design check: reviewer, 2026-12-19.
**Done record:** 2026-12-20, commit 611c1a2, 74 code lines, 93 test lines, review: Approved with Advisories (no Blocking or Major findings)

## Goal

`swift test --package-path ClerkKit` runs on a Mac with only the Command Line Tools. `ProfileName.validate` returns the saved form of a valid name, and refuses each name that breaks CLERK-001-R03.

## Requirements

**CLERK-001-R03** The app must limit `name` to 1 to 40 characters, unique among profiles, ignoring case.
**Why:** The name shows in Settings, the Recent Activity list, and the Filing Log, where a long name does not fit. Author default.

- Example: "Personal" and "personal" cannot both exist.
- Example: " Work " is saved as "Work".

The feature's **Data** section adds: 1 to 40 characters after spaces are removed at the start and the end.

## Current state

- No source code exists. `ClerkKit/` holds only the acceptance test files of the first tasks. No project file can be copied.
- The build Mac has the Command Line Tools with Swift 6.4. The manifest needs Swift 6.0 or later.
- `docs/project/architecture.md`, section "Build layout", gives the full package layout. This task starts it with the `ClerkModel` target only.
- Each later task adds its own target, with the allowed imports as its `dependencies`. CLERK-011-T01 adds the executable target `clerk`.
- `ClerkKit/Tests/ClerkModelTests/ProfileNameTests.swift`: the acceptance tests of this task. They do not compile until this task adds `ProfileName`.

## Changes

- `ClerkKit/Package.swift` (new): the package manifest, with this exact content. Later tasks add the other targets. [src: CLERK-ADR-001]

    ```swift
    // swift-tools-version: 6.0
    import PackageDescription

    let package = Package(
        name: "ClerkKit",
        platforms: [.macOS(.v15)],
        products: [
            .library(name: "ClerkModel", targets: ["ClerkModel"]),
        ],
        targets: [
            .target(name: "ClerkModel"),
            .testTarget(name: "ClerkModelTests", dependencies: ["ClerkModel"]),
        ]
    )
    ```

- `ClerkKit/Sources/ClerkModel/ProfileName.swift` (new): add `import Foundation`, for `CharacterSet` and `compare(_:options:)`. Add `public enum ProfileName`, with no cases. [src: CLERK-001-R03, new]
    - `public static let maxLength = 40`. [src: CLERK-001-R03, new]
    - `public static func validate(_ raw: String, existingNames: [String]) throws(ProfileNameError) -> String`. [src: CLERK-001-R03, new]
    - `validate` removes white space and line breaks at the start and the end of `raw`. Use `CharacterSet.whitespacesAndNewlines`. This rule includes the spaces of the feature's **Data** section, and also removes tabs and line breaks. Spaces inside the name stay as they are: "Tax  Forms" stays "Tax  Forms". [src: CLERK-001-R03, new]
    - `validate` counts characters with `String.count`. An emoji or "é" is one character. [src: CLERK-001-R03, new]
    - `validate` checks in this order: empty, then too long, then duplicate. It throws the first error that it finds. [src: CLERK-001-R03, new]
    - Empty: the trimmed name has 0 characters. Throw `.empty`. [src: CLERK-001-R03, new]
    - Too long: the trimmed name has more than 40 characters. Throw `.tooLong(count:)` with the trimmed count. [src: CLERK-001-R03, new]
    - Duplicate: a name in `existingNames` is equal to the trimmed name, ignoring case. Compare with `compare(_:options: [.caseInsensitive]) == .orderedSame`. Throw `.duplicate(existing:)` with the existing name, as stored. This comparison also ignores the case of letters outside ASCII: "É" equals "é". [src: CLERK-001-R03, new]
    - Else return the trimmed name. [src: CLERK-001-R03, new]
    - `existingNames` holds the names of the other profiles. For a rename, the caller leaves out the name of the profile that it renames. [src: new]
    - `validate` does not trim the items of `existingNames`. They are saved names, so they are trimmed already. [src: CLERK-001-R03, new]
- `ClerkKit/Sources/ClerkModel/ProfileName.swift` (new): add `public enum ProfileNameError: Error, Equatable, Sendable`, with the cases `empty`, `tooLong(count: Int)`, and `duplicate(existing: String)`. [src: CLERK-001-R03, new]
    - Add `public var message: String`. It gives the text that the app shows. The exact texts are in **Errors**. [src: CLERK-001-R03, new]

## Data and examples

| `raw` | `existingNames` | Result |
| --- | --- | --- |
| `"Personal"` | `[]` | returns `"Personal"` |
| `" Work "` | `["Personal"]` | returns `"Work"` |
| `"personal"` | `["Personal"]` | throws `.duplicate(existing: "Personal")` |
| `""` | `[]` | throws `.empty` |
| `"   "` | `[]` | throws `.empty` |
| 40 times `"a"` | `[]` | returns the 40 characters |
| 41 times `"a"` | `[]` | throws `.tooLong(count: 41)` |
| 41 times `"a"` | `["Personal"]` | throws `.tooLong(count: 41)`. Too long comes before duplicate. |

## Errors

- `.empty`: `message` is "Enter a profile name." [src: CLERK-001-R03, new]
- `.tooLong(count:)`: `message` is "The name can have 40 characters or fewer." The message is the same for each count. [src: CLERK-001-R03, new]
- `.duplicate(existing:)`: `message` is "A profile named \"<existing>\" already exists." For example: "A profile named \"Personal\" already exists." [src: CLERK-001-R03, new]

## Controls

**Access:** None. The function has no caller yet. The Settings screen of CLERK-001-T09 calls it for the User role.
**Input:** `raw` is accepted only when it has 1 to 40 characters after trimming, and no name in `existingNames` is equal to it, ignoring case. Each other value throws `ProfileNameError`. [src: CLERK-001-R03]
**Output:** None. The function returns a string to its caller and shows nothing.
**Data:** The feature's **Data** section gives `name` the sensitivity Personal. The function keeps the name only in memory, and writes no log line. CLERK-001-T02 stores the name. [src: docs/features/CLERK-001-filing-profiles/CLERK-001-FEATURE.md]
**Limits:** None. The 40-character limit is in **Input**.

## Acceptance tests

**Test file:** `ClerkKit/Tests/ClerkModelTests/ProfileNameTests.swift`
**Run:** `swift test --package-path ClerkKit --filter ProfileNameTests`

1. `emptyNamesAreRefused`
    - Kind: example
    - Given: `existingNames` is `[]`.
    - When: `validate` gets `""`, then `"   "`, then `"\n\t"`.
    - Then: each call throws `ProfileNameError.empty`, and its `message` is "Enter a profile name."
2. `lengthLimitIs40Characters`
    - Kind: example
    - Given: `existingNames` is `[]`.
    - When: `validate` gets 40 times `"a"`, then 41 times `"a"`, then `" "` plus 40 times `"b"` plus `" "`.
    - Then: the first call returns 40 times `"a"`. The second throws `.tooLong(count: 41)` with the message "The name can have 40 characters or fewer." The third returns 40 times `"b"`.
3. `duplicatesIgnoreCaseAndNamesAreTrimmed`
    - Kind: example
    - Automates: CLERK-001-Q02
    - Given: `existingNames` is `["Personal"]`.
    - When: `validate` gets `"personal"`, then `"PERSONAL "`, then `" Work "`.
    - Then: the first two calls throw `.duplicate(existing: "Personal")` with the message "A profile named \"Personal\" already exists." The third returns `"Work"`.
4. `eachNameIsAcceptedOnlyInsideTheLimits`
    - Kind: property
    - Given: 500 names from a seeded generator in the test file. Each name is 1 to 100 letters, digits, or "é", with 0 to 3 spaces before and after.
    - When: `validate` gets each name, with `existingNames` `[]`.
    - Then: a name whose trimmed form has 1 to 40 characters returns the trimmed form. Each other name throws `.tooLong(count:)` with the trimmed count.

## Keep working

- None. This task adds the first code.

## Not in this task

- The `Profile` type and the profile store. Done in CLERK-001-T02.
- The other `ClerkKit` targets. Each task that needs a target adds it: `ClerkStorage` in CLERK-001-T02, `ClerkText` in CLERK-002-T04.
- The Xcode project and the app target. Done in CLERK-006-T04, the first app task.
- The display of the name errors on screen. Done in CLERK-001-T09.

## Questions

None.

## Work log

Add a row when a session ends before the task is done, and when an approach fails. The next session reads this log first, so that it does not try a failed approach again.

| Date | What was tried | Result | Next step |
| --- | --- | --- | --- |
