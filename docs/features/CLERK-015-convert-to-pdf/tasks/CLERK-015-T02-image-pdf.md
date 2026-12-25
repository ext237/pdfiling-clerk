# CLERK-015-T02: Image to PDF

**Status:** Done
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R04
**Files:** `ClerkKit/Sources/ClerkText/ImagePDF.swift`
**Tests:** `ImagePDFTests`

## Goal

`ImagePDF.make(from:paper:)` turns an image file into PDF data, one page per image.

## Current state

- `ImagePDF.swift` has a stub. Keep the name, the signature and the doc comment. Add private helpers in the same file.
- `RebuildParts.jpeg(_ image: CGImage, quality: Double) -> CGImage?` (in ClerkText) returns a JPEG-backed copy of an image; drawing it into a PDF stores JPEG data.

## Changes

1. Open the file: `guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), let type = CGImageSourceGetType(source) as String?, CGImageSourceGetCount(source) > 0 else { return nil }`.
2. The images to use: all indexes `0..<CGImageSourceGetCount(source)` when `type` is `UTType.tiff.identifier`, otherwise only index 0.
3. For each index, read the orientation: `(CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any])?[kCGImagePropertyOrientation] as? Int ?? 1`.
4. Get the picture for the page:
   - When `type == UTType.jpeg.identifier` and the orientation is 1: `CGImageSourceCreateImageAtIndex(source, index, nil)` is decoded data, so instead make a JPEG-backed image from the file bytes: `guard let provider = CGDataProvider(url: url as CFURL) else { return nil }` and `CGImage(jpegDataProviderSource: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)`.
   - Otherwise make the upright picture: `CGImageSourceCreateThumbnailAtIndex(source, index, options)` with options `[kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: max(width, height)]`, where width and height are the pixel size from the properties (`kCGImagePropertyPixelWidth`, `kCGImagePropertyPixelHeight`). When `type` is JPEG or `UTType.heic.identifier` or `UTType.heif.identifier`, pass the upright picture through `RebuildParts.jpeg(picture, quality: 0.9)`. Other types are drawn as they are (stored without loss).
5. The page size: let `width` and `height` be the picture's `width` and `height` as Double. The paper turned the way of the picture is `(max(paper.width, paper.height), min(...))` when `width > height`, otherwise `(min, max)`. `scale = min(paperWidth / width, paperHeight / height)`; the page is `CGRect(x: 0, y: 0, width: width * scale, height: height * scale)`.
6. Write the PDF into `NSMutableData` with `CGDataConsumer(data:)` and `CGContext(consumer:mediaBox:nil)`: for each picture `beginPage(mediaBox:)` with its page rect (`var box = rect; context.beginPage(mediaBox: &box)`), `context.draw(picture, in: rect)`, `context.endPage()`. Then `context.closePDF()` and return the data. Return nil when any picture cannot be made.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `ImagePDFTests` tests pass, and no test that passed before fails.
