# TIDY-26: comments and doc comments

**Status:** Ready
**Feature:** milestone 3 review, tidy-up
**Covers:** code tidiness
**Files:** `ClerkKit/Sources/ClerkStorage/SettingsStoreLinks.swift`, `ClerkKit/Sources/ClerkStorage/SettingsStoreProfiles.swift`
**Tests:** `SettingsStoreTests`

## Goal

The code reads cleanly: no comment repeats what the next line says, and each public item says what it is. The behavior does not change.

## Current state

The files work and their tests pass. Some comments only narrate the next line, such as `// Create the directory` above `createDirectory`, or `// Check profile filter` above an `if` on the profile. Some `public` items have no `///` doc comment.

## Changes

1. Delete each `//` comment that only says what the next line does. Keep a comment that says why, or that names a requirement such as `CLERK-005-R06`. Keep every `///` doc comment.
2. Give each `public` type, function, property, initializer and enum case with no `///` comment a one-line `///` comment in plain words, present tense, such as `/// The name of the profile.` Put it right above the item, above any `@` attribute.
3. Change nothing else: no code, no names, no strings, no blank-line changes other than at removed comments.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The files build, the tests in `SettingsStoreTests` pass, and no test that passed before fails.
