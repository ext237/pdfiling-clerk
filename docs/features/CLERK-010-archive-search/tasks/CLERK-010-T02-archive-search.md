# CLERK-010-T02: Archive search

**Status:** Ready
**Feature:** [CLERK-010](../CLERK-010-FEATURE.md)
**Covers:** CLERK-010-R02, CLERK-010-R03, CLERK-010-R09, CLERK-010-R10
**Files:** `ClerkKit/Sources/ClerkIndex/ArchiveSearch.swift`
**Tests:** `ArchiveSearchTests`

## Goal

`ArchiveIndex.search(_:)` finds the PDFs whose names, filing data, keywords or page text hold each term of the query, with the profile and folder filters, and gives the matching pages with an excerpt.

## Current state

- `ArchiveSearch.swift` has `SearchQuery`, `PageMatch`, `SearchHit`, and `extension ArchiveIndex` with `search(_:)` calling `fatalError`. Keep them. Add `private` helper functions in the same extension, each at most 40 lines.
- In `ArchiveIndex` (same module): `database: SQLiteDatabase`, `static let columnList` (the 12 entry columns, in order), and `static func entry(from row: [SQLiteValue]) -> IndexEntry?`, which reads a row of those 12 columns.
- `database.query(_ sql: String, _ values: [SQLiteValue]) throws -> [[SQLiteValue]]`. `SQLiteValue` has `.integer(Int64)`, `.text(String)`, `.real(Double)`, `.null`, and the helpers `asText()`, `asInteger()`.
- The tables: `entry` (with `id INTEGER PRIMARY KEY`), and the FTS5 table `page_text (text, entry_id UNINDEXED, page UNINDEXED)`.
- `SearchTerms.parse(_:)` gives the folded terms; `SearchTerms.fold(_:)` folds a string; `SearchTerms.ftsPhrase(_:)` gives the FTS5 phrase of a term.

## Changes

1. `private func filteredEntries(_ query: SearchQuery) throws -> [(id: Int64, entry: IndexEntry)]`:
   - `SELECT id, \(Self.columnList) FROM entry`. For each row: the id is `row[0].asInteger()`, and the entry is `Self.entry(from: Array(row.dropFirst()))`. Skip a row where either is nil.
   - Keep an entry only when `query.profileIDs` is empty or holds `entry.profileID`, and `query.categories` is empty or holds the folder: the text of `entry.archivePath` before its first `/` (the whole path when it has none).
2. `private static func metadataText(_ entry: IndexEntry) -> String`: join with `" "` the archive path, each keyword, and each non-nil field of `entry.filingData` (originalFilename, filedFilename, entity, documentType, category, documentDate). Return `SearchTerms.fold` of it.
3. `private func entriesWithPageText(_ term: String) throws -> Set<Int64>`: `SELECT DISTINCT entry_id FROM page_text WHERE page_text MATCH ?` with `.text(SearchTerms.ftsPhrase(term))`.
4. `private func pageMatches(entryID: Int64, terms: [String]) throws -> [PageMatch]`:
   - Return `[]` when `terms` is empty.
   - `SELECT page, snippet(page_text, 0, '', '', '…', 24) FROM page_text WHERE page_text MATCH ? AND entry_id = ? ORDER BY page`, with `.text(terms.map(SearchTerms.ftsPhrase).joined(separator: " OR "))` and `.integer(entryID)`.
   - Each row gives `PageMatch(page: Int(page), excerpt: String(snippet.prefix(200)))`.
5. `search(_:)`:
   - `terms = SearchTerms.parse(query.text)`. For each term, get `entriesWithPageText(term)` once (a list of sets, in term order).
   - Keep an entry when, for each term at position `index`, `metadataText(entry).contains(term)` or the set at `index` holds its id.
   - Sort: an entry with a `filingData?.documentDate` comes before one without; two dates compare as strings, larger first; else by `archivePath` ascending.
   - Take the first `query.limit`, and make a `SearchHit(entry:pages:)` for each with `pageMatches(entryID:terms:)`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `ArchiveSearchTests` pass, and no test that passed before fails.
