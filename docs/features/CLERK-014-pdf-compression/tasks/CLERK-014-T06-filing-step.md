# CLERK-014-T06: Filing step

**Status:** To do (supervisor)
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R07, R08, R09, R10, R13, R14

## Goal

A PDF that goes to a category folder is made smaller in the app's temporary folder before the staged move copies it.

## Changes

1. `PDFShrink.shrink(_:settings:qpdf:timeLimit:) -> ShrinkResult` in ClerkEngine: copy the PDF into the temporary folder; skip when it is signed, locked, encrypted, or has the mark; rebuild the scanned pages (T05) into a PDFKit document; write it; run the lossless rewrite (T01); check pages and text (R09); keep the smaller file (R08); return the file to publish and the sizes.
2. The staged move publishes the shrunk file in place of a copy of the source, writes the mark with the tags, and checks the source fingerprint as before.
3. The Filing Log reason ends with the sizes (R13).
