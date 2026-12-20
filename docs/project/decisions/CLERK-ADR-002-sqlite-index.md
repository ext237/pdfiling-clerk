# CLERK-ADR-002: SQLite from macOS for the archive index

The archive index uses the SQLite library of macOS, with FTS5 for full-text search, and no third-party wrapper.

**Status:** Accepted
**Accepted by:** ext237, 2026-12-19
**Replaces:** None.
**Replaced by:** None.
**Stated in:** [architecture.md](../architecture.md), "Archive index database"

## Problem

The spec names a SQLite database for the index (spec section 13.1). Search needs full-text search of page text with page numbers (CLERK-010). The project adds no third-party package without the owner's approval.

## Options

### Option 1: The macOS SQLite library through `import SQLite3`, with a small wrapper in `ClerkIndex`

- Gains: No new package. FTS5 is part of the macOS SQLite library. No dependency to update or check.
- Costs: The team writes a small wrapper for statements, bindings, and errors.

### Option 2: A third-party wrapper, such as GRDB

- Gains: A tested API with migrations and FTS support.
- Costs: A new dependency, with a dependency report, updates, and advisories to follow.

### Option 3: SwiftData or Core Data

- Gains: Apple frameworks.
- Costs: No FTS5 full-text search with page excerpts. The index schema is not plain SQLite.

## Decision

Option 1. It meets the search requirements with no new package. The wrapper is small, and only `ClerkIndex` uses it.

## Effects

| Area | Effect |
| --- | --- |
| Security | Statements use bound parameters only. No query text comes from string joins. |
| Performance | FTS5 meets the 1-second target of CLERK-010-R16. A test with 10,000 PDFs checks it. |
| Operations | The database is in the App Group container. A lost database is rebuilt (CLERK-005-R07). |
| Accessibility | None |

## Going back

Replace the wrapper with GRDB. The schema stays the same. Cost: the wrapper and its tests.

## Links

- Requirements: CLERK-005-R01, CLERK-010-R02, CLERK-010-R16.
- Tests: CLERK-010-Q06.
- Discussion: None.
