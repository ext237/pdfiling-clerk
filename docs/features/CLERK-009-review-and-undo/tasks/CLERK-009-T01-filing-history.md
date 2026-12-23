# CLERK-009-T01: Filing history store

**Status:** Ready
**Feature:** [CLERK-009](../CLERK-009-FEATURE.md)
**Covers:** CLERK-009-R31, CLERK-009-R33, CLERK-009-R34
**Files:** `ClerkKit/Sources/ClerkIndex/FilingHistory.swift`
**Tests:** `FilingHistoryTests`

## Goal

`FilingHistory` stores one row for each moved PDF, and lists them newest first, a page at a time, with a profile filter and a search.

## Current state

- `FilingHistory.swift` has `HistoryEntry`, and `FilingHistory` with `init(url:)`, `add`, and `page` as stubs that throw, and a working `transaction`. Keep the names, signatures and doc comments. Add `private` helpers, each at most 40 lines.
- `SQLiteDatabase` works: `init(url:)`, `execute`, `run(_:_:)`, `query(_:_:) -> [[SQLiteValue]]`, `transaction`. `SQLiteValue`: `.null`, `.integer(Int64)`, `.real(Double)`, `.text(String)`.
- `ArchiveIndex.init(url:)` in `ArchiveIndex.swift` already opens a database, checks it with `PRAGMA quick_check`, and makes a damaged file new. Do the same here.
- `FilingOutcome` (in `ClerkModel`) is a `String` enum: store `outcome.rawValue`, read with `FilingOutcome(rawValue:)`; skip a row whose outcome does not read.

## Changes

1. The schema:

```sql
CREATE TABLE IF NOT EXISTS history (
    id INTEGER PRIMARY KEY,
    time REAL NOT NULL,
    profile_id TEXT NOT NULL,
    profile_name TEXT NOT NULL,
    old_name TEXT NOT NULL,
    new_location TEXT NOT NULL,
    path TEXT NOT NULL,
    outcome TEXT NOT NULL,
    reason TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS history_profile ON history (profile_id, id);
```

2. `init(url:)`: as `ArchiveIndex.init(url:)`: open, `PRAGMA quick_check` must give `[[.text("ok")]]`, run the schema. On any error, remove the file and its `-wal`, `-shm` and `-journal` files with `try?`, and open it again.
3. `add`: `INSERT INTO history (time, profile_id, profile_name, old_name, new_location, path, outcome, reason) VALUES (?, ?, ?, ?, ?, ?, ?, ?)`, with `profileID.uuidString`. Then return the ID from `SELECT last_insert_rowid()`.
4. `page`: build the `WHERE` parts and their values in order:
   - `id < ?` with `before`, when `before` is not nil.
   - `profile_id = ?` with `profileID.uuidString`, when `profileID` is not nil.
   - When `search` is not empty: `(old_name LIKE ? ESCAPE '\' OR new_location LIKE ? ESCAPE '\')`, with the same pattern twice. The pattern is `%` + the search with each `\`, `%` and `_` given a `\` before it + `%`.
   - Join the parts with ` AND `, after `WHERE` (no `WHERE` when there are none). Then `ORDER BY id DESC LIMIT ?` with `.integer(Int64(limit))`.
   - Select `id, time, profile_id, profile_name, old_name, new_location, path, outcome, reason`, and make a `HistoryEntry` from each row.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `FilingHistoryTests` pass, and no test that passed before fails.
