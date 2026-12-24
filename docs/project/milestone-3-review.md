# Milestone 3 review

**Date:** 2026-12-24
**Scope:** the whole codebase, with extra care for everything since the milestone 2 review (merge 1c3bd3c): the Filing Log history, archive search, settings backup and restore, the `clerk` commands and the background job, learned sorting rules, Filed by, the new model answer format, and the starter folders.
**Who did what:** Codex did the code review (correctness, performance, tidiness). Claude did the security review, checked each Codex finding against the code, and made the fixes. The local coder (qwen3-coder:30b) removed narrating comments and added doc comments, one or two files per task: 24 of 27 tasks passed; in the other 3 it changed nothing, and Claude finished them. Codex split the long files and functions, one file per run; Claude removed two force unwraps it added and checked that its rewrite of the date check behaves the same.

## Checks run

| Check | Result |
| --- | --- |
| `swift test`, all suites | 307 tests pass. |
| `swift test --sanitize=thread` | No data race reported. |
| `swiftlint` | 0 errors, 40 warnings (none of them missing doc comments or functions over 60 lines). The missing-docs rule is now on. |
| Debug build of the app | Builds. |
| Entitlements | Sandbox, App Group, user-selected folders read-write, app-scope bookmarks, network client. No change since milestone 2. |
| Search timing, 10,000 PDFs of 3 pages | A common word: 9.4 s before, 0.2 s after. Building the index: 52 s before, about 2 s after. |
| Real model, 6 sample texts | One folder listed: 1 of 6 right before, 5 of 6 after. The starter folders: 4 of 6 before, 6 of 6 after (15 folders); 5 of 6 with the 20 folders. |

## Fixed in the review

| Finding | Severity | Fix | PR |
| --- | --- | --- | --- |
| With one folder in the archive, the model put every PDF in it. | Important | The model names the subject before it looks for a listed folder; "none fits" is its own null answer; the folder list comes after the document. | #38 |
| Search for a common word took 9.4 s in a 10,000-PDF archive, and text reading slowed as the archive grew: each lookup of one PDF's pages read the whole full-text table. | Important, performance | Page rows are numbered by PDF, so a PDF's pages are one row range. Older indexes are renumbered once, in a transaction. | #41 |
| The Filing Log history kept account numbers and amounts in reasons, which the move log removes. | Important, privacy | The history uses the same redaction. | #41 |
| A rule suspended by a folder removal stayed suspended after the model filed the same issuer and type into a new folder. | Minor | It becomes active again. | #41 |
| A restore whose rules could not be saved said nothing. | Minor | It shows a message. | #41 |
| An index row with an unreadable profile ID was given a random profile ID. | Minor | The row is skipped. | #41 |
| In Learned rules only mode, unreadable rules sent every PDF to needs-review. | Minor | The PDF stays in the ingest folder with a reason. | #41 |
| Two processes opening the history at once after an upgrade could fail to add the Filed by column. | Minor | The second one sees the column and goes on. | #41 |
| Narrating comments, public items without doc comments, trailing spaces, files over 250 lines, functions over 60 lines. | Tidy | Removed, added, split. | #42, and a trailing-space commit on main |

## Checked, no change

- **SQL:** every value is a bound parameter. The only text put into SQL is fixed column lists and fixed conditions. Search terms go to FTS5 as quoted phrases with doubled quotes, so a search cannot change the query.
- **Backup restore:** the file is at most 5 MB and 10,000 rules. Profile names, links and folder names are checked before anything is replaced. A backup holds no folder bookmarks, so a restored profile asks for folder access again. The model address must still be on this Mac (`localhost`, `127.0.0.1`, `::1`), so a crafted backup cannot send document text elsewhere.
- **Rules from a backup** are not checked for dates or long numbers the way learned rules are. Their text reaches only file names (which go through the same sanitizer as the model's, so no `/`, `:` or `..`), PDF keywords and the Filing Log. Accepted: a backup is the user's own file.
- **Date labels of rules** are matched as plain text, never as a pattern, and the six date patterns have no nested repeats, so a long text cannot make them slow.
- **`clerk` commands** run inside the sandboxed app. The shim passes its arguments quoted. The background job runs the app's own program with one fixed argument.
- **Codex findings not taken:** "a linked profile in a backup is not checked" (it is); "the history column upgrade is not transactional" (`ALTER TABLE ADD COLUMN` is atomic in SQLite; the two-process case is fixed); "a rule save that fails is not reported" (learning is best-effort, and the PDF is filed either way); "the index refresh compares fingerprints in a loop" (only PDFs that moved are compared; 1,000 moved PDFs take milliseconds); "search reads every entry" (about 100 ms for 10,000 PDFs, off the main thread, after a 250 ms pause in typing).

## Left for later

- Search filters by profile and folder in Swift after reading every entry. Fine at 10,000 PDFs; move the filters into SQL if archives grow past about 50,000.
- Drafts not built: CLERK-010 T04 (more search filters), CLERK-010 T05 (numbers, due dates and amounts), CLERK-011 T07 (background check interval).
