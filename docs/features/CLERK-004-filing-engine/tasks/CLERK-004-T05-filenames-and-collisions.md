# CLERK-004-T05: Filenames and collisions

**Status:** Ready
**Feature:** [CLERK-004](../CLERK-004-FEATURE.md)
**Covers:** CLERK-004-R15, CLERK-004-R16, CLERK-004-R19, CLERK-004-S01 (name part)
**Files:** `ClerkKit/Sources/ClerkEngine/FilingName.swift`
**Tests:** `namesFollowDatePrecision`, `namesAreOneSafeComponent`, `longNamesStayWithin255Bytes`, `existingNamesGetASuffix`

## Goal

`FilingName` makes the filename of a filed PDF: `<date> - <entity> - <document type>.pdf`, each name one safe path component, at most 255 UTF-8 bytes, with a numeric suffix when the name is taken.

## Current state

`FilingName.swift` has `maxBytes`, `maxSuffix`, and stubs `sanitize`, `make` and `available`. Keep the names, the signatures and the doc comments. Add `private static` helpers. `LogRedaction.redact(_ text: String) -> String` (same module) replaces each run of 6 or more digits, and each money amount, with `[removed]`.

## Changes

1. `sanitize(_ name: String) -> String?`, in this order:
    1. `var text = LogRedaction.redact(name)`.
    2. Replace each `/`, `\`, `:`, and each scalar in `CharacterSet.controlCharacters`, with `-`. Build the result scalar by scalar.
    3. Trim `.whitespaces`. Remove each `.` at the start. Trim `.whitespaces` again.
    4. Return nil when `text` is empty, else `text`.
2. `make(date:entity:documentType:suffix:) -> String?`:
    1. `sanitize` the entity and the document type. Return nil when either one is nil.
    2. `let tail = suffix >= 2 ? " (\(suffix)).pdf" : ".pdf"`. The name is `date + " - " + entity + " - " + type + tail`.
    3. While `name.utf8.count > maxBytes`: remove the last `Character` of the longer one (in UTF-8 bytes) of entity and type; when they are equal, of the entity. Never remove the last character of either. Then trim `.whitespaces` at the end of the shortened part, and build the name again.
3. `available(date:entity:documentType:exists:) -> String?`: for `suffix` from 1 to `maxSuffix`, `make` the name; return nil when `make` gives nil; return the first name where `exists(name)` is false. Return nil when all are taken.

## Example

`make(date: "2021-03-31", entity: "Citizens Bank", documentType: "Statement", suffix: 2)` gives `2021-03-31 - Citizens Bank - Statement (2).pdf`. `sanitize("../../etc/passwd")` gives `-..-etc-passwd`.

## Done when

The four tests in `FilingNameTests` pass, and no test that passed before fails.
