# CLERK-007-T01: Category list and folders

**Status:** Done
**Feature:** [CLERK-007](../CLERK-007-FEATURE.md)
**Covers:** CLERK-007-R02, CLERK-007-R03, CLERK-007-R04, CLERK-007-R20

## Goal

A new profile gets the 15 starter categories, checked. A scan of the archive root keeps the unchecked and removed states. The first PDF of a category creates its folder, or uses an existing folder with the same name, ignoring case.

## Built by other tasks

- R02: profile creation in `ClerkModel/ProfileSettings.swift` (CLERK-001-T02) adds `FilingCategory.starterCategoryNames`, checked.
- R03, R04: `FilingPipeline` (CLERK-004-T07-SUB2) picks the existing folder ignoring case, else a new folder that the staged move creates. Tests: `validPdfIsFiledInItsExistingCategoryFolder`, `newCategoryIsCreatedAndReported`.
- R20: `CategoryScan` (CLERK-007-T05). Test: `aScanKeepsTheStateOfEachCategory`.

No code of its own.
