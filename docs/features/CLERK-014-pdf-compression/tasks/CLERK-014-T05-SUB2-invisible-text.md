# CLERK-014-T05-SUB2: Invisible text

**Status:** Ready
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R05
**Files:** `ClerkKit/Sources/ClerkText/RebuildParts.swift`
**Tests:** `invisibleLinesAreTextAtTheirPlace`

## Goal

`RebuildParts.drawInvisible` draws OCR lines as invisible text, each one where it was read and as wide as its place.

## Current state

- `pageImage` and `jpeg` are done. Change only `drawInvisible(_:in:context:)`. Keep the names, the signatures and the doc comments.

## Changes

For each line:
1. `let place = CGRect(x: box.minX + line.box.minX * box.width, y: box.minY + line.box.minY * box.height, width: line.box.width * box.width, height: line.box.height * box.height)`.
2. `let font = CTFontCreateWithName("Helvetica" as CFString, place.height, nil)`.
3. `let attributes: [NSAttributedString.Key: Any] = [NSAttributedString.Key(kCTFontAttributeName as String): font]`, and `let ctLine = CTLineCreateWithAttributedString(NSAttributedString(string: line.text, attributes: attributes))`.
4. `let width = CTLineGetTypographicBounds(ctLine, nil, nil, nil)`. Skip the line when `width <= 0`.
5. `context.saveGState()`, `context.setTextDrawingMode(.invisible)`, `context.translateBy(x: place.minX, y: place.minY + place.height * 0.2)`, `context.scaleBy(x: place.width / width, y: 1)`, `context.textPosition = .zero`, `CTLineDraw(ctLine, context)`, `context.restoreGState()`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The test passes, and no test that passed before fails.
