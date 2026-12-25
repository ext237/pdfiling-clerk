# CLERK-014-T03-SUB2: Colour

**Status:** Ready
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R04
**Files:** `ClerkKit/Sources/ClerkText/ScannedPageParts.swift`
**Tests:** `colourIsFound`

## Goal

`ScannedPageParts.hasColor(_:box:)` tells whether a page has colour.

## Current state

- `imageSize(of:)` is done. Change only `hasColor(_:box:)`. Keep the names, the signatures and the doc comments.

## Changes

1. `width = 64`, `height = max(1, Int((64 * box.height / box.width).rounded()))`.
2. Make a `CGContext(data: nil, width:, height:, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)`. Return false when it is nil.
3. Fill it white. Scale it by `CGFloat(width) / box.width` and `CGFloat(height) / box.height`, translate by `-box.minX, -box.minY`, and call `drawPDFPage(pageRef)`.
4. Read the pixels: `guard let data = context.data else { return false }`, then `let bytes = data.bindMemory(to: UInt8.self, capacity: width * height * 4)`. Each pixel is 4 bytes: red, green, blue, unused.
5. Return true when any pixel has `max(red, green, blue) - min(red, green, blue) > 24`. Use `Int` for the sums.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The test passes, and no test that passed before fails.
