# CLERK-014-T05-SUB1: Page image

**Status:** Ready
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R04
**Files:** `ClerkKit/Sources/ClerkText/RebuildParts.swift`
**Tests:** `thePageImageHasTheSizeOfItsDpi`, `aJpegKeepsTheSizeAndShrinksWithQuality`

## Goal

`RebuildParts.pageImage` draws a PDF page into a bitmap at a resolution, and `RebuildParts.jpeg` stores an image as a JPEG.

## Current state

- `RebuildParts.swift` has stubs. Change only `pageImage` and `jpeg`. Keep the names, the signatures and the doc comments.

## Changes

`pageImage(_:box:dpi:gray:)`:
1. `width = Int((box.width / 72 * dpi).rounded())`, `height` the same with `box.height`.
2. With `gray`: `CGColorSpaceCreateDeviceGray()` and `CGImageAlphaInfo.none.rawValue`. Else `CGColorSpaceCreateDeviceRGB()` and `CGImageAlphaInfo.noneSkipLast.rawValue`.
3. `CGContext(data: nil, width:, height:, bitsPerComponent: 8, bytesPerRow: 0, space:, bitmapInfo:)`; return nil when it is nil.
4. Fill it white (`CGColor(gray: 1, alpha: 1)`), set `interpolationQuality = .high`, scale by `CGFloat(width) / box.width` and `CGFloat(height) / box.height`, translate by `-box.minX, -box.minY`, `drawPDFPage(pageRef)`.
5. Return `context.makeImage()`.

`jpeg(_:quality:)`:
1. `let data = NSMutableData()`; `CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil)`; return nil when it is nil.
2. `CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)`; return nil when `CGImageDestinationFinalize` is false.
3. `guard let provider = CGDataProvider(data: data)`, then return `CGImage(jpegDataProviderSource: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The two tests pass, and no test that passed before fails.
