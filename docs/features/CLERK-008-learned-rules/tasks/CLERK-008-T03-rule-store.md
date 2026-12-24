# CLERK-008-T03: Rule store

**Status:** Ready
**Feature:** [CLERK-008](../CLERK-008-FEATURE.md)
**Covers:** CLERK-008-R06, CLERK-008-R07, CLERK-008-R08, CLERK-008-R11, CLERK-008-R14, CLERK-008-R16, CLERK-008-R19, CLERK-008-R22
**Files:** `ClerkKit/Sources/ClerkIndex/RuleStore.swift`
**Tests:** `RuleStoreTests`

## Goal

`RuleStore` saves the sorting rules in SQLite. A rule with the same profile, issuer and type updates the saved rule and keeps its state and count.

## Current state

- `RuleStore.swift` has the schema, `init(url:)` (done, do not change it), and nine methods with empty bodies. Fill in the bodies. Keep the names, signatures and doc comments. Add `private` helpers, each at most 40 lines.
- `SQLiteDatabase` (same module): `run(_ sql: String, _ values: [SQLiteValue])` and `query(_ sql: String, _ values: [SQLiteValue]) -> [[SQLiteValue]]`. `SQLiteValue` is `.null`, `.integer(Int64)`, `.real(Double)`, `.text(String)`. Add a `private extension SQLiteValue` in this file with `func text() -> String?`, `func integer() -> Int64?` and `func real() -> Double?` (each returns its case's value or nil).
- `SearchTerms.fold(_ text: String) -> String` (same module) folds case and accents.
- `SortingRule` (in `ClerkModel`): `id`, `profileID`, `issuer`, `documentType`, `matchTerms: [String]`, `categoryID`, `dateMethod: DateMethod` (`label: String?`, `precision: DatePrecision`, a `String` raw value enum), `state: RuleState` (`String` raw values), `filedCount: Int`, `updatedAt: Double`, and a memberwise init with these labels.

## Changes

1. A `private static func key(_ text: String) -> String`: `SearchTerms.fold(text).split(whereSeparator: \.isWhitespace).joined(separator: " ")`.
2. Columns, in the order of the schema: `id` and `profile_id` and `category_id` are `uuidString`; `issuer_key` is `key(issuer)`; `type_key` is `key(documentType)`; `terms` is the JSON of `matchTerms` (`JSONEncoder`, as UTF-8 text); `date_label` is the label or `.null`; `date_precision` and `state` are raw values; `filed_count` is `.integer`; `updated_at` is `.real`.
3. `save`: one statement:
   ```sql
   INSERT INTO rules (id, profile_id, issuer, document_type, issuer_key, type_key, terms, category_id,
                      date_label, date_precision, state, filed_count, updated_at)
   VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
   ON CONFLICT (profile_id, issuer_key, type_key) DO UPDATE SET
       issuer = excluded.issuer, document_type = excluded.document_type, terms = excluded.terms,
       category_id = excluded.category_id, date_label = excluded.date_label,
       date_precision = excluded.date_precision, updated_at = excluded.updated_at
   ```
4. A `private func select(_ condition: String, _ values: [SQLiteValue]) throws -> [SortingRule]`: `SELECT id, profile_id, issuer, document_type, terms, category_id, date_label, date_precision, state, filed_count, updated_at FROM rules` + condition + ` ORDER BY issuer_key, type_key`. A row that does not convert is skipped.
5. `rules(profileID:)`: condition `""` for nil, else ` WHERE profile_id = ?`. `activeRules`: ` WHERE profile_id = ? AND state = 'active'`. `rule(id:)`: ` WHERE id = ?`, first row or nil.
6. `setState`: `UPDATE rules SET state = ? WHERE id = ?`. `delete`: `DELETE FROM rules WHERE id = ?`. `recordFiling`: `UPDATE rules SET filed_count = filed_count + 1 WHERE id = ?`. `assignCategory`: `UPDATE rules SET category_id = ?, state = 'active', updated_at = ? WHERE id = ?`. `suspendRules`: `UPDATE rules SET state = 'suspended' WHERE category_id = ?`.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `RuleStoreTests` pass, and no test that passed before fails.
