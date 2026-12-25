# CLERK-014-T03-SUB1: Image size

**Status:** Ready
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R03
**Files:** `ClerkKit/Sources/ClerkText/ScannedPageParts.swift`
**Tests:** `theImageSizeOfAScan`, `aPageWithNoImageHasNoSize`

## Goal

`ScannedPageParts.imageSize(of:)` returns the pixel size of the only image of a PDF page.

## Current state

- `ScannedPageParts.swift` has stubs. Change only `imageSize(of:)`. Keep the names, the signatures and the doc comments.
- A scan page of the tests holds: page dictionary → `Resources` → `XObject` → one entry such as `Im1`, a stream whose dictionary has `Subtype` `/Image`, `Width` 2550 and `Height` 3300.

## Changes

Write `imageSize(of:)` with this code, and finish the marked part:

```swift
guard let page = pageRef.dictionary else { return nil }
var resources: CGPDFDictionaryRef?
guard CGPDFDictionaryGetDictionary(page, "Resources", &resources), let resources else { return nil }
var xobjects: CGPDFDictionaryRef?
guard CGPDFDictionaryGetDictionary(resources, "XObject", &xobjects), let xobjects else { return nil }
let found = SizeList()
CGPDFDictionaryApplyBlock(xobjects, { _, object, list in
    var stream: CGPDFStreamRef?
    guard CGPDFObjectGetValue(object, .stream, &stream), let stream,
          let info = CGPDFStreamGetDictionary(stream) else { return true }
    // Read the name "Subtype" with CGPDFDictionaryGetName(info, "Subtype", &name), where
    // var name: UnsafePointer<CChar>?. When String(cString: name) is "Image", read the integers
    // "Width" and "Height" with CGPDFDictionaryGetInteger (var width: CGPDFInteger = 0), and append
    // CGSize(width: Int(width), height: Int(height)) to the list:
    // list.map { Unmanaged<SizeList>.fromOpaque($0).takeUnretainedValue() }?.sizes.append(...)
    return true
}, Unmanaged.passUnretained(found).toOpaque())
return found.sizes.count == 1 ? found.sizes[0] : nil
```

Add this private class in the same file:

```swift
private final class SizeList {
    var sizes: [CGSize] = []
}
```

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The two tests pass, and no test that passed before fails.
