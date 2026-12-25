# CLERK-015-T03-SUB3: Styles

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R07
**Files:** `ClerkKit/Sources/ClerkText/HTMLCleaner.swift`
**Tests:** `HTMLCleanerStyleTests`, `HTMLCleanerTests`

## Goal

Fill in `cleanStyles(in:)`.

## Current state

`HTMLCleaner.swift` has `clean(_:)` (done), which parses the HTML and calls `removeElements(in:)`, `removePictures(in:)`, `removeAttributes(in:)` and `cleanStyles(in:)`. Keep every name, signature and doc comment. Change only the functions named below. Add private helpers in the same file.

## Changes

Search with a path that starts with `.//`, never `//`: the element may no longer belong to its parsed document, and a `//` search then finds nothing.

1. Add a private function `cleanStyle(_ css: String) -> String`:
   - Remove every `@import` rule: `NSRegularExpression` pattern `@import[^;]*;?`, option `.caseInsensitive`, replaced with `""`.
   - Replace every `url(...)` that is not `data:` with `none`: pattern `url\(\s*['"]?(?!data:)[^)]*\)`, option `.caseInsensitive`. In a Swift string literal the pattern is `#"url\(\s*['"]?(?!data:)[^)]*\)"#`.
   - Use `regex.stringByReplacingMatches(in: css, range: NSRange(css.startIndex..., in: css), withTemplate: ...)`. Create each regex with `try?` and return `css` unchanged when it is nil.
2. `style` attributes: for each `XMLElement` of `(try? root.nodes(forXPath: ".//*[@style]")) ?? []`, read `attribute(forName: "style")`, and set its `stringValue` to `cleanStyle` of the old value.
3. `style` elements: for each node of `(try? root.nodes(forXPath: ".//style")) ?? []`, set `node.stringValue = cleanStyle(node.stringValue ?? "")`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `HTMLCleanerStyleTests` and `HTMLCleanerTests` tests pass, and no test that passed before fails.
