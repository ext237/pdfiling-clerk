# CLERK-015-T04: Text on PDF pages

**Status:** Ready
**Feature:** [CLERK-015](../CLERK-015-FEATURE.md)
**Covers:** CLERK-015-R05, CLERK-015-R06
**Files:** `ClerkKit/Sources/ClerkText/AttributedPDF.swift`
**Tests:** `AttributedPDFTests`

## Goal

`AttributedPDF.render(_:paper:margin:)` lays out styled text, with its pictures, on as many PDF pages as it needs.

## Current state

`AttributedPDF.swift` has a stub on the main actor. Keep the name, the signature, `@MainActor` and the doc comment.

## Changes

Use TextKit with one text container for each page. This code was tried and works; write it, split into private helpers so no function is long:

```swift
let inner = CGSize(width: paper.width - 2 * margin, height: paper.height - 2 * margin)
let storage = NSTextStorage(attributedString: text)
let layout = NSLayoutManager()
storage.addLayoutManager(layout)
var containers: [NSTextContainer] = []
repeat {
    let container = NSTextContainer(size: inner)
    layout.addTextContainer(container)
    containers.append(container)
    _ = layout.glyphRange(for: container)   // lays out the text that fits
} while NSMaxRange(layout.glyphRange(for: containers[containers.count - 1])) < layout.numberOfGlyphs
    && containers.count < 2000

let data = NSMutableData()
var box = CGRect(origin: .zero, size: paper)
guard let consumer = CGDataConsumer(data: data as CFMutableData),
      let context = CGContext(consumer: consumer, mediaBox: &box, nil) else { return nil }
for container in containers {
    context.beginPDFPage(nil)
    context.saveGState()
    context.translateBy(x: 0, y: paper.height)
    context.scaleBy(x: 1, y: -1)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
    let range = layout.glyphRange(for: container)
    let origin = CGPoint(x: margin, y: margin)
    layout.drawBackground(forGlyphRange: range, at: origin)
    layout.drawGlyphs(forGlyphRange: range, at: origin)
    NSGraphicsContext.restoreGraphicsState()
    context.restoreGState()
    context.endPDFPage()
}
context.closePDF()
return data as Data
```

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Keep each function short: add private helper functions in the same file. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The `AttributedPDFTests` tests pass, and no test that passed before fails.
