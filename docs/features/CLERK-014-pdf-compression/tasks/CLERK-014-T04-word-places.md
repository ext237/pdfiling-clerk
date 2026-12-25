# CLERK-014-T04: Word places

**Status:** Ready
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R05
**Files:** `ClerkKit/Sources/ClerkText/LineRecognizer.swift`
**Tests:** `LineRecognizerTests`

## Goal

`VisionLineRecognizer.recognizeLines(in:)` returns each line of text that Vision finds in an image, with its place.

## Current state

- `LineRecognizer.swift` has `RecognizedLine`, the protocol `PageLineRecognizer`, and `VisionLineRecognizer` with a stub `recognizeLines(in:)` that returns `[]`. Keep the names, the signatures and the doc comments.
- `PageTriage.swift` has `VisionTextRecognizer`, which reads text the same way but without places. Read it as an example. Do not change it.

## Changes

1. Make a `VNRecognizeTextRequest` with `recognitionLevel = .accurate` and `usesLanguageCorrection = true`.
2. Perform it with `VNImageRequestHandler(cgImage: image, options: [:])`.
3. For each observation in `request.results ?? []`, take `topCandidates(1).first?.string`. Skip the observation when there is none, or when the string is empty after trimming whitespace.
4. The place is `observation.boundingBox`: it is already from 0 to 1 with the origin at the bottom left. Keep it as it is.
5. Sort the lines from top to bottom: a higher `box.maxY` comes first; when two lines have the same `maxY`, the lower `box.minX` comes first.
6. Return the lines as `RecognizedLine(text:box:)`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `LineRecognizerTests` pass, and no test that passed before fails.
