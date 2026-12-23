# CLERK-005-T02: Archive index store

**Status:** Ready
**Feature:** [CLERK-005](../CLERK-005-FEATURE.md)
**Covers:** CLERK-005-R01, CLERK-005-R05, CLERK-005-R07, CLERK-005-R18, CLERK-005-R23
**Files:** `ClerkKit/Sources/ClerkIndex/ArchiveIndex.swift`
**Tests:** `ArchiveIndexTests`

## Goal

`ArchiveIndex` stores, finds, moves, and removes index entries and their page text.

## Current state

- `ArchiveIndex.swift` has the class with stub methods that throw. Keep the names, the signatures, and the doc comments. Add `private` helpers, each at most 40 lines.
- `SQLiteDatabase` works: `execute(_:)`, `run(_:_:)`, `query(_:_:) -> [[SQLiteValue]]`, `transaction(_:)`. `SQLiteValue` cases: `.null`, `.integer(Int64)`, `.real(Double)`, `.text(String)`.
- `IndexEntry` and `FilingData` are in `IndexEntry.swift`. `FilingData` is `Codable`.

## Changes

1. The schema, a private static string run with `execute`:

```sql
CREATE TABLE IF NOT EXISTS entry (
    id INTEGER PRIMARY KEY,
    profile_id TEXT NOT NULL,
    archive_path TEXT NOT NULL,
    byte_size INTEGER NOT NULL,
    modified_at REAL NOT NULL,
    current_fingerprint TEXT NOT NULL,
    original_fingerprint TEXT,
    original_byte_size INTEGER,
    page_count INTEGER NOT NULL,
    keywords TEXT NOT NULL,
    tags_written INTEGER NOT NULL,
    filing_data TEXT,
    text_read INTEGER NOT NULL DEFAULT 0,
    UNIQUE (profile_id, archive_path)
);
CREATE INDEX IF NOT EXISTS entry_size ON entry (profile_id, byte_size);
CREATE INDEX IF NOT EXISTS entry_original_size ON entry (profile_id, original_byte_size);
CREATE VIRTUAL TABLE IF NOT EXISTS page_text USING fts5 (text, entry_id UNINDEXED, page UNINDEXED);
```

2. `init(url:)`:
   - Let `existed = FileManager.default.fileExists(atPath: url.path)`.
   - A private static `open(_ url: URL) throws -> SQLiteDatabase` makes the database, runs `PRAGMA quick_check` with `query` and throws `SQLiteError(code: 11, message: "The index is damaged.")` when the first row is not `[.text("ok")]`, then runs the schema.
   - `do { database = try Self.open(url); wasCreated = !existed } catch { remove the files at url.path, url.path + "-wal", url.path + "-shm", and url.path + "-journal" with try?; database = try Self.open(url); wasCreated = true }`.
3. Store `profile_id` as `profileID.uuidString`, `keywords` as a JSON array string (`JSONEncoder`), `filing_data` as JSON text or NULL, `tags_written` and `text_read` as 0 or 1. Read them back the same way.
4. One private column list `"profile_id, archive_path, byte_size, modified_at, current_fingerprint, original_fingerprint, original_byte_size, page_count, keywords, tags_written, filing_data, text_read"`, and a private `entry(from row: [SQLiteValue]) -> IndexEntry?` that reads the 12 columns in that order. Every select uses that list.
5. `upsert`: `INSERT INTO entry (<the first 11 columns>) VALUES (?, ...) ON CONFLICT (profile_id, archive_path) DO UPDATE SET byte_size = excluded.byte_size, ...` for each of the 9 columns after `archive_path`. It does not set `text_read`.
6. `entry(profileID:path:)`: `SELECT <columns> FROM entry WHERE profile_id = ? AND archive_path = ?`.
7. `entries(profileID:)`: `... WHERE profile_id = ? ORDER BY id`.
8. `entries(profileID:byteSize:)`: `... WHERE profile_id = ? AND (byte_size = ? OR original_byte_size = ?) ORDER BY id`.
9. `entriesWithoutText(profileID:)`: `... WHERE profile_id = ? AND text_read = 0 ORDER BY id`.
10. `move`: `UPDATE entry SET archive_path = ? WHERE profile_id = ? AND archive_path = ?`.
11. A private `entryID(profileID:path:) throws -> Int64?` with `SELECT id FROM entry WHERE ...`.
12. `remove`: in one `transaction`, with the id: `DELETE FROM page_text WHERE entry_id = ?`, then `DELETE FROM entry WHERE id = ?`. Do nothing when there is no id.
13. `setPageTexts`: in one `transaction`, with the id (do nothing when there is none): `DELETE FROM page_text WHERE entry_id = ?`. For `nil`: `UPDATE entry SET text_read = 0 WHERE id = ?`. For a list: insert each text with `INSERT INTO page_text (text, entry_id, page) VALUES (?, ?, ?)`, page numbers from 1, then `UPDATE entry SET text_read = 1 WHERE id = ?`.
14. `pageTexts`: `SELECT text FROM page_text WHERE entry_id = ? ORDER BY page`. Return `[]` when there is no id.

The lint fails on a force unwrap (`!`) and on a name shorter than 3 characters, such as `i`.

## Done when

The tests in `ArchiveIndexTests` pass, and no test that passed before fails.
