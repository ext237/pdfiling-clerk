# CLERK-014-T03-SUB3: Image coverage

**Status:** Ready
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R03
**Files:** `ClerkKit/Sources/ClerkText/ScannedPageParts.swift`
**Tests:** `theCoverageIsWhereTheImageIsDrawn`

## Goal

`ScannedPageParts.imageCoverage(of:box:)` tells how much of the page the drawn images cover, by reading where the page content draws them.

## Current state

- `imageSize` and `hasColor` are done. Change only `imageCoverage(of:box:)`, and add the private types below. Keep the names, the signatures and the doc comments.
- A scan page of the tests has the content `q 612 0 0 792 0 0 cm /Im1 Do Q`: `cm` sets the matrix that maps the unit square to where the image is drawn, and `Do` draws the image.

## Changes

Read the content with `CGPDFScanner`. The callbacks are C functions: they cannot capture anything, so they get the state from the `info` pointer.

```swift
private final class CoverageState {
    var stack: [CGAffineTransform] = [.identity]
    var drawn: [CGRect] = []
    static func from(_ info: UnsafeMutableRawPointer?) -> CoverageState? {
        info.map { Unmanaged<CoverageState>.fromOpaque($0).takeUnretainedValue() }
    }
}
```

1. `guard let table = CGPDFOperatorTableCreate() else { return nil }`.
2. Set four callbacks with `CGPDFOperatorTableSetCallback(table, "q") { _, info in ... }` and the same for `"Q"`, `"cm"` and `"Do"`:
   - `q`: append the last matrix of the stack again.
   - `Q`: remove the last matrix when the stack has more than one.
   - `cm`: pop six numbers with `CGPDFScannerPopNumber(scanner, &value)` (`var value: CGPDFReal = 0`); they come off in reverse order, so the first popped is `f`, then `e`, `d`, `c`, `b`, `a`. Make `CGAffineTransform(a: a, b: b, c: c, d: d, tx: e, ty: f)` and set the last matrix of the stack to `matrix.concatenating(last)`.
   - `Do`: append `CGRect(x: 0, y: 0, width: 1, height: 1).applying(last)` to `drawn`.
3. `let state = CoverageState()`, `let stream = CGPDFContentStreamCreateWithPage(pageRef)`, `let scanner = CGPDFScannerCreate(stream, table, Unmanaged.passUnretained(state).toOpaque())`, `CGPDFScannerScan(scanner)`, then `CGPDFScannerRelease(scanner)`, `CGPDFContentStreamRelease(stream)`, `CGPDFOperatorTableRelease(table)`.
4. Return nil when `state.drawn` is empty. Else add up the area of each drawn rect's intersection with `box`, divide by the area of `box`, and return the result, at most 1.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The test passes, and no test that passed before fails.
