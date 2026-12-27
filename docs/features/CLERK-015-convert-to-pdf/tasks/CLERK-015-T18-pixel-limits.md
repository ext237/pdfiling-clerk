# CLERK-015-T18: Pixel limits

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R04, CLERK-014-R04
**Files:** `ClerkKit/Sources/ClerkText/ImagePDF.swift`, `ClerkKit/Sources/ClerkText/RebuildParts.swift`
**Tests:** `PixelLimitTests`, `ImagePDFTests`, `RebuildPartsTests`, `ScannedPageRebuildTests`

## Goal

A small file cannot fill the memory: a picture is drawn at most 10,000 pixels on its longest side, and a page is never drawn with more than 200 million pixels.

## Current state

- `ImagePDF.getPicture` keeps the file's own JPEG bytes when the type is JPEG and the orientation is 1. Otherwise it makes a thumbnail with `kCGImageSourceThumbnailMaxPixelSize` set to the longest side of the picture, so the whole picture is decoded.
- `RebuildParts.pageImage(_:box:dpi:gray:)` makes a bitmap of `box` at `dpi`, whatever its size.

## Changes

1. In `ImagePDF`, `maxSide` and `drawnSide(width:height:)` are there; `drawnSide` is a stub. Make it return `min(max(width, height), maxSide)` and remove the stub comment.
2. In `getPicture`: read the width and height from `properties` before the JPEG check. Keep the file's own JPEG bytes only when, in addition, `max(width, height) <= maxSide`. In the thumbnail options, use `drawnSide(width: width, height: height)` for `kCGImageSourceThumbnailMaxPixelSize`.
3. In `RebuildParts`, `maxPixels` is there. Change its doc comment to "The most pixels a page is drawn with." and, in `pageImage` after the width and height are worked out, `guard width > 0, height > 0, width * height <= maxPixels else { return nil }`. Add to its doc comment: "Nil when the bitmap would have more than `maxPixels` pixels."

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `PixelLimitTests`, `ImagePDFTests`, `RebuildPartsTests` and `ScannedPageRebuildTests` tests pass, and no test that passed before fails.
