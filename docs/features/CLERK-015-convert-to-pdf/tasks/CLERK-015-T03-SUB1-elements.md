# CLERK-015-T03-SUB1: Elements and pictures

**Status:** Done
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R07
**Files:** `ClerkKit/Sources/ClerkText/HTMLCleaner.swift`
**Tests:** `HTMLCleanerElementTests`

## Goal

Fill in `removeElements(in:)` and `removePictures(in:)`.

## Current state

`HTMLCleaner.swift` has `clean(_:)` (done), which parses the HTML and calls `removeElements(in:)`, `removePictures(in:)`, `removeAttributes(in:)` and `cleanStyles(in:)`. Keep every name, signature and doc comment. Change only the functions named below. Add private helpers in the same file.

## Changes

Search with a path that starts with `.//`, never `//`: the element may no longer belong to its parsed document, and a `//` search then finds nothing.

1. `removeElements(in:)`: for each `name` in `removedElements`, get the nodes with `(try? root.nodes(forXPath: ".//\(name)")) ?? []` and call `detach()` on each one.
2. `removePictures(in:)`: get the nodes of `"//img"` the same way. For each node, read the source with `(node as? XMLElement)?.attribute(forName: "src")?.stringValue ?? ""`. Keep the node only when the source, lowercased, starts with `"data:"`; otherwise call `detach()` on it.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `HTMLCleanerElementTests` tests pass, and no test that passed before fails.
