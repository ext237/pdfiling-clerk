# CLERK-015-T03: HTML cleaner

**Status:** Split into SUB1 (elements), SUB2 (attributes), SUB3 (styles)
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R07
**Files:** `ClerkKit/Sources/ClerkText/HTMLCleaner.swift`
**Tests:** `HTMLCleanerTests`

## Goal

`HTMLCleaner.clean(_:)` returns HTML that can be drawn without loading anything from outside.

## Current state

`HTMLCleaner.swift` has a stub. Keep the name, the signature and the doc comment. Add private helpers in the same file.

## Changes

1. Parse with the built-in tidy parser: `guard let document = try? XMLDocument(data: Data(html.utf8), options: [.documentTidyHTML]), let root = document.rootElement() else { return "" }`.
2. Remove elements: for each name in `["script", "noscript", "iframe", "frame", "frameset", "object", "embed", "applet", "video", "audio", "source", "track", "link", "base", "meta", "form", "svg"]`, run `(try? root.nodes(forXPath: "//\(name)")) ?? []` and call `detach()` on each node.
3. Pictures: for each `XMLElement` of `//img`, keep it only when its `src` attribute (`element.attribute(forName: "src")?.stringValue`) starts with `data:`, ignoring case; otherwise `detach()` it.
4. Attributes: for each `XMLElement` of `//*`, remove (`element.removeAttribute(forName:)`) every attribute whose lowercased name starts with `on`, or is `srcset`, `background`, `poster`, `lowsrc` or `dynsrc`. Read the names first with `element.attributes?.compactMap(\.name)`, then remove.
5. Styles: in each `style` attribute value, and in the `stringValue` of each `//style` element, replace every `url(...)` whose address (after an optional quote) does not start with `data:` with `none`, and remove every `@import` line. Use `NSRegularExpression` with the pattern `url\\(\\s*['"]?(?!data:)[^)]*\\)` and the option `.caseInsensitive`.
6. Return `root.xmlString` (the root element only, with no DOCTYPE line).

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `HTMLCleanerTests` tests pass, and no test that passed before fails.
