# CLERK-014-T02: Settings

**Status:** In progress (supervisor)
**Feature:** [CLERK-014](../CLERK-014-FEATURE.md)
**Covers:** CLERK-014-R01, CLERK-014-R02

## Goal

The compression settings in each profile, the Compression page of Settings, and the searchable checkbox in Settings > Profile.

## Changes

1. `CompressionSettings`, `ImageLevel` and `OriginalHandling` in ClerkModel; `ProfileSettings.compression`, nil meaning the defaults. Done in the first commit of the feature.
2. `SettingsModel.setCompression(_:_:)` saves the own settings of a profile that has no link.
3. `CompressionView`: a profile picker, then the Smaller files section (lossless toggle), the Scanned pages section (compress toggle, level picker with one line per level, grayscale toggle), and the Original file section (radio group). A linked profile shows its source's settings, turned off.
4. Settings > Profile: **Make scanned pages searchable**, under Rename files.
5. A Compression tab in `SettingsRoot`, with the pause notice.
