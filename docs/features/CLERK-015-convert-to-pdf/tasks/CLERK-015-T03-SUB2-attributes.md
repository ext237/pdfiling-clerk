# CLERK-015-T03-SUB2: Attributes

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R07
**Files:** `ClerkKit/Sources/ClerkText/HTMLCleaner.swift`
**Tests:** `HTMLCleanerAttributeTests`

## Goal

Fill in `removeAttributes(in:)`.

## Current state

`HTMLCleaner.swift` has `clean(_:)` (done), which parses the HTML and calls `removeElements(in:)`, `removePictures(in:)`, `removeAttributes(in:)` and `cleanStyles(in:)`. Keep every name, signature and doc comment. Change only the functions named below. Add private helpers in the same file.

## Changes

Search with a path that starts with `.//`, never `//`: the element may no longer belong to its parsed document, and a `//` search then finds nothing.

1. Get every element with `(try? root.nodes(forXPath: ".//*")) ?? []`, and add `root` itself to the list. Skip a node that is not an `XMLElement`.
2. For each element, read the attribute names first: `let names = element.attributes?.compactMap(\.name) ?? []`.
3. Then, for each name: when `name.lowercased()` starts with `"on"`, or is one of `"srcset"`, `"background"`, `"poster"`, `"lowsrc"`, `"dynsrc"`, call `element.removeAttribute(forName: name)`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `HTMLCleanerAttributeTests` tests pass, and no test that passed before fails.
