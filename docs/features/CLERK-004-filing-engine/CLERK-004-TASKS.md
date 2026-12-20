# CLERK-004-TASKS: Filing engine, log, and crash recovery

The task map for the feature, in build order.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Feature:** [CLERK-004-FEATURE.md](CLERK-004-FEATURE.md)

## Project facts

- Source folders: `ClerkKit/Sources/<component>/`, as in `docs/project/architecture.md`.
- Test command for `ClerkKit`: `swift test --package-path ClerkKit`. It works with the Command Line Tools and Swift Testing.
- App folder: `App/PDFilingClerk/`. App tasks need Xcode. Xcode 27.3 is installed on the build Mac (preflight, 2026-12-20).
- Test command for app tasks: `xcodebuild test -project App/PDFilingClerk.xcodeproj -scheme PDFilingClerk`.
- Main component: `ClerkEngine`.
- A **Depends on** cell can name a task of another feature. Build that task first.
- Read these sections of `docs/project/architecture.md` before you start: "Build layout", "Shared state and locks". They give all the rules of the decision records.

## Tasks

| Task | Title | Result | Covers | Depends on | Estimate | Tier | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CLERK-004-T01 | Thinnest filing path | With a stub result, the engine moves one PDF to `Banks/2021-03-31 - Citizens Bank - Statement.pdf`, with intent and result records. | CLERK-004-R07, CLERK-004-R15, CLERK-004-R21, CLERK-004-R24 | CLERK-001-T02 | 60 min | t4 | Draft |
| CLERK-004-T02 | Intake scan | The scan finds PDFs in each enabled ingest folder, and skips category, reserved, and other-profile folders and links. | CLERK-004-R01, CLERK-004-R02, CLERK-004-R05, CLERK-004-R06 | CLERK-004-T01 | 60 min | t3 | Draft |
| CLERK-004-T03 | Queue | A PDF starts after 3 stable seconds. PDFs run one at a time, oldest first. Held PDFs and nested duplicates are skipped. | CLERK-004-R08, CLERK-004-R09, CLERK-004-R10, CLERK-004-R11 | CLERK-004-T02 | 45 min | t2 | Draft |
| CLERK-004-T04 | Log file | The log has one JSON line for each record, a single writer, and no secret. A broken last line is ignored. | CLERK-004-R28, CLERK-004-R29, CLERK-004-R30, CLERK-004-R31, CLERK-004-R32 | CLERK-004-T01 | 60 min | t3 | Draft |
| CLERK-004-T05 | Filenames | Names follow the date precision, are sanitized to 255 bytes, and get ` (2)` when the name exists. | CLERK-004-R16, CLERK-004-R19 | CLERK-004-T01 | 45 min | t3 | Draft |
| CLERK-004-T06 | Destination checks | A destination outside the allowed folders, or in another profile, is refused. No step overwrites a file. | CLERK-004-R17, CLERK-004-R18, CLERK-004-R33 | CLERK-004-T05 | 45 min | t4 | Draft |
| CLERK-004-T07 | Routing | Each result goes to the place in the Routing table. New category folders are not scanned. | CLERK-004-R12, CLERK-004-R13, CLERK-004-R14, CLERK-004-R20 | CLERK-004-T06, CLERK-002-T06, CLERK-003-T02 | 60 min | t2 | Draft |
| CLERK-004-T08 | Staged move | The engine verifies the staged copy, writes the `staged` record, publishes it, and removes the source only after verification. | CLERK-004-R22, CLERK-004-R23, CLERK-004-R27 | CLERK-004-T06 | 60 min | t4 | Draft |
| CLERK-004-T09 | Failures | An unwritable log stops each change. A file error keeps the source and logs `error`. A full disk turns processing off. | CLERK-004-R25, CLERK-004-R34, CLERK-004-R35 | CLERK-004-T08 | 45 min | t3 | Draft |
| CLERK-004-T10 | Crash recovery | At the start of a run, each interrupted operation follows the Recovery table. | CLERK-004-R26 | CLERK-004-T08 | 60 min | t4 | Draft |
| CLERK-004-T11 | Queue an old subfolder | A subfolder of a shared root is scanned when the user adds it. A category folder is refused. | CLERK-004-R03, CLERK-004-R04 | CLERK-004-T02 | 30 min | t2 | Draft |
| CLERK-004-T12 | Add Folder to Queue on screen | A shared-root profile shows **Add Folder to Queue** in its settings. | CLERK-004-R36 | CLERK-004-T11, CLERK-001-T09 | 30 min | t2 | Draft |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
