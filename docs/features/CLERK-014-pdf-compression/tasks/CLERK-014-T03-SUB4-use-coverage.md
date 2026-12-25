# CLERK-014-T03-SUB4: Use the coverage

**Status:** Ready
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R03
**Files:** `ClerkKit/Sources/ClerkText/ScannedPageCheck.swift`
**Tests:** `ScannedPageCheckTests`

## Goal

`ScannedPageCheck.facts(of:)` uses where the image is drawn to tell whether it covers the page.

## Current state

- `facts(of:)` is written. It checks the aspect ratio of the image (`imageCoversPage`), which cannot tell an image drawn on half the page.
- `ScannedPageParts.imageCoverage(of:box:)` is done.

## Changes

1. After the aspect check, add: `guard let coverage = ScannedPageParts.imageCoverage(of: pageRef, box: box), coverage >= 0.9 else { return nil }`.
2. Change nothing else.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `ScannedPageCheckTests` pass, and no test that passed before fails.
