# CLERK-014-T07: Original file

**Status:** To do (supervisor)
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R11, CLERK-014-R12

## Goal

The original of a changed PDF goes to the Trash, to Original Copies, or is deleted, as the profile says.

## Changes

1. `Original Copies` joins `CategoryName.reservedNames`.
2. After the filed copy is checked, the staged move handles the source: `trashItem`, a move to `Original Copies` with a free name, or `removeItem`. When `trashItem` fails, the source goes to `Original Copies` and the reason says so.
