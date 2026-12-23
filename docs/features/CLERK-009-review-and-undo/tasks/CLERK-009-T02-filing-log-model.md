# CLERK-009-T02: Filing Log model

**Status:** Ready
**Feature:** [CLERK-009](../CLERK-009-FEATURE.md)
**Covers:** CLERK-009-R32, CLERK-009-R33, CLERK-009-R34, CLERK-009-R35
**Files:** `ClerkKit/Sources/ClerkApp/FilingLogModel.swift`
**Tests:** `FilingLogModelTests`

## Goal

`FilingLogModel` loads the filing history a page at a time, newest first, with a search and a profile filter, and shows a PDF in Finder.

## Current state

- `FilingLogModel.swift` has `ProfileChoice`, and `FilingLogModel` with its properties, `init`, and five methods that call `fatalError`. Keep the names, signatures and doc comments. Add `private` helpers, each at most 40 lines.
- `FilingHistory` (in `ClerkIndex`) gives `page(profileID: UUID?, search: String, before: Int64?, limit: Int) throws -> [HistoryEntry]`: newest first, entries with an `entryID` below `before`, at most `limit`. `HistoryEntry.entryID` is an `Int64`.

## Changes

1. A `private func loadFirstPage()`: sets `entries` to `fetch(before: nil)`, and `hasMore` to `entries.count == Self.pageSize`.
2. A `private func fetch(before: Int64?) -> [HistoryEntry]`: `(try? history?.page(profileID: profileID, search: search, before: before, limit: Self.pageSize)) ?? []`.
3. `reload()`: `profiles = loadProfiles()`, then `loadFirstPage()`.
4. `setSearch(_:)`: sets `search`, then `loadFirstPage()`. `setProfile(_:)`: sets `profileID`, then `loadFirstPage()`.
5. `entryAppeared(_:)`: do nothing unless `hasMore` is true and `entry.entryID == entries.last?.entryID`. Otherwise get `fetch(before: entry.entryID)`, append it to `entries`, and set `hasMore` to `page.count == Self.pageSize`.
6. `showInFinder(_:)`: `message = reveal(entry) ? nil : Self.missingMessage`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `FilingLogModelTests` pass, and no test that passed before fails.
