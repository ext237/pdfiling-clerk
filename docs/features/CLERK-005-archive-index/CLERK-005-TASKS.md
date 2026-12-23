# CLERK-005-TASKS: Archive index, tags, and duplicate check

The task map for the feature, in build order.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Feature:** [CLERK-005-FEATURE.md](CLERK-005-FEATURE.md)

**Milestone:** 3. Re-planned on 2026-12-23. The supervisor builds T06.

## Project facts

- Source folders: `ClerkKit/Sources/<component>/`, as in `docs/project/architecture.md`.
- Test command for `ClerkKit`: `swift test --package-path ClerkKit`. It works with the Command Line Tools and Swift Testing.
- Main component: `ClerkIndex`.
- A **Depends on** cell can name a task of another feature. Build that task first.
- Read these sections of `docs/project/architecture.md` before you start: "Build layout", "Archive index database". They give all the rules of the decision records.

## Tasks

| Task | Title | Result | Covers | Depends on | Status |
| --- | --- | --- | --- | --- | --- |
| CLERK-005-T01 | SQLite wrapper | `SQLiteDatabase` runs statements with bound parameters. | CLERK-005-R01 | None | Done |
| CLERK-005-T02 | Archive index store | `ArchiveIndex` stores, finds, moves, and removes entries and page text, and makes a damaged file new. | CLERK-005-R01, R05, R07, R18, R23 | T01 | Done |
| CLERK-005-T03 | Refresh | A refresh records added, moved, changed, and deleted PDFs in category folders, and keeps each entry when the archive is missing. A new index fills from the app data in the PDFs. | CLERK-005-R02, R04, R05, R08, R22, R23, R24 | T02 | Done |
| CLERK-005-T04 | Duplicate check | A PDF whose SHA-256 matches a verified entry of its own profile is a duplicate of the oldest entry. | CLERK-005-R17, R18, R19, R20, R21 | T02 | Done |
| CLERK-005-T05 | Tag writer | Keywords merge with no duplicates, and app data is written. Protected PDFs and failed writes keep their bytes. | CLERK-005-R11, R12, R13, R14, R15 | T02 | Done |
| CLERK-005-T06 | Filing with the index | Each PDF refreshes the index, then the duplicate check, before OCR. A filed PDF is tagged and in the index at once. When no PDF waits, archived PDFs get their text. | CLERK-005-R03, R06, R09, R10, R16, R25 | T03, T04, T05 | Done |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

**Gap:** CLERK-005-R10 asks the main window to show "Rebuilding the index of [profile]". A rebuild runs inside the refresh before the first PDF, so no duplicate check can start during it, but the main window shows the current file, not that line.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-23 | Re-planned for milestone 3: smaller coder tasks; the rebuild is a refresh of a new index plus the text fill. | Owner moved CLERK-005 to milestone 3. |
| 2026-12-20 | Marked the map for milestone 2. Removed retired requirements from **Covers**. | The scope baseline in PROJECT.md puts this feature in milestone 2. Necessity review of the feature. Owner approval: pending. |
