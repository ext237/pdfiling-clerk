# CLERK-015-T17-SUB1: Outside addresses in any element

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R07, R10
**Files:** `ClerkKit/Sources/ClerkText/HTMLCleaner.swift`
**Tests:** `HTMLCleanerRemoteElementTests`, `HTMLCleanerElementTests`, `HTMLCleanerAttributeTests`, `HTMLCleanerStyleTests`, `HTMLCleanerTests`

## Goal

No element of a cleaned page keeps an address outside the file, whatever the element or attribute is called. Only a link (`a href`) keeps its address, because a link loads nothing.

## Current state

`HTMLCleaner` removes the elements in `removedElements`, pictures whose source is not `data:`, some attributes by name (`shouldRemoveAttribute(named:)`), and outside `url(...)` in styles. An element it does not know, such as `<image src="https://...">` or `<input type="image" src="https://...">`, keeps its address.

## Changes

1. Add `"input"`, `"image"` and `"bgsound"` to `removedElements`, and the same words to the doc comment of `clean`.
2. Add `private static func isOutsideAddress(_ value: String) -> Bool` with a doc comment: true when `value`, trimmed of `.whitespacesAndNewlines` and lowercased, starts with `"http:"`, `"https:"`, `"ftp:"`, `"file:"` or `"//"`.
3. In `removeAttributes(in:)`, for each attribute of each element, also remove it when `isOutsideAddress(value)` is true, where `value` is `element.attribute(forName: name)?.stringValue ?? ""`, unless the element's `name` is `"a"` and the attribute is `"href"`. Keep the removal by name as it is. Add to the doc comment of `removeAttributes`: "and every attribute whose value is an outside address, except the `href` of a link."

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `HTMLCleanerRemoteElementTests`, `HTMLCleanerElementTests`, `HTMLCleanerAttributeTests`, `HTMLCleanerStyleTests` and `HTMLCleanerTests` tests pass, and no test that passed before fails.
