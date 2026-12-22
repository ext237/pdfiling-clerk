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
| CLERK-004-T01 | Log writer | Each operation writes a flushed intent record and a result record with one `operation_id` to `pdf-sort-log.jsonl` in the top ingest folder. One writer at a time. An incomplete last line is ignored. A reason has no account number or amount. | CLERK-004-R21, CLERK-004-R24, CLERK-004-R28, CLERK-004-R29, CLERK-004-R30, CLERK-004-R31, CLERK-004-R32, CLERK-004-S04, CLERK-004-S05 | CLERK-001-T02 | 90 min | t3 | Ready |
| CLERK-004-T02 | Intake scan and queue | A scan finds the PDFs of each enabled ingest folder, and only the loose PDFs of a shared root. It skips category, reserved, and other-profile folders, follows no links, and gives a PDF in two profiles to the deepest one. The engine starts a PDF only after its copy is complete. It starts one PDF at a time, oldest first. It skips a PDF with a hold or an open issue. | CLERK-004-R01, CLERK-004-R02, CLERK-004-R05, CLERK-004-R06, CLERK-004-R08, CLERK-004-R10, CLERK-004-R11, CLERK-004-R37, CLERK-004-S02 | CLERK-004-T01 | 90 min | t3 | Draft |
| CLERK-004-T03 | Queue | Retired. Merged into CLERK-004-T02. | None. | CLERK-004-T02 | 45 min | t2 | Retired |
| CLERK-004-T04 | Log file | Retired. Merged into CLERK-004-T01. | None. | CLERK-004-T01 | 60 min | t3 | Retired |
| CLERK-004-T05 | Filenames and collisions | Each filed PDF gets the name with the precision of its date. Each name from the result is one safe path component. An existing name gets a numeric suffix. | CLERK-004-R15, CLERK-004-R16, CLERK-004-R19, CLERK-004-S01 | CLERK-004-T01 | 45 min | t3 | Draft |
| CLERK-004-T06 | Destination checks | A destination outside the allowed folders, or in another profile, is refused. No step overwrites a file. | CLERK-004-R17, CLERK-004-R18, CLERK-004-R33, CLERK-004-S01, CLERK-004-S03 | CLERK-004-T05 | 45 min | t4 | Draft |
| CLERK-004-T07 | Routing | Each result goes to the place in the Routing table. New category folders are not scanned. | CLERK-004-R12, CLERK-004-R13, CLERK-004-R14, CLERK-004-R20 | CLERK-004-T06, CLERK-002-T06, CLERK-003-T02 | 60 min | t2 | Draft |
| CLERK-004-T08 | Staged move | The engine verifies the staged copy, writes the `staged` record, publishes it, and removes the source only after verification. | CLERK-004-R22, CLERK-004-R23, CLERK-004-R27, CLERK-004-S03 | CLERK-004-T06 | 60 min | t4 | Draft |
| CLERK-004-T09 | Failures | An unwritable log stops each change. A file error keeps the source and logs `error`. A full disk turns processing off. | CLERK-004-R25, CLERK-004-R34, CLERK-004-R35 | CLERK-004-T08 | 45 min | t3 | Draft |
| CLERK-004-T10 | Crash recovery | At the start of a run, each interrupted operation follows the Recovery table. Builds in milestone 2. | CLERK-004-R26, CLERK-004-S05 | CLERK-004-T08 | 60 min | t4 | Draft |
| CLERK-004-T11 | Add a folder to the queue | A shared-root profile has **Add Folder to Queue**. The engine scans the added subfolder. A category folder is refused with the reason. Builds in milestone 2. | CLERK-004-R03, CLERK-004-R04, CLERK-004-R36 | CLERK-004-T02, CLERK-001-T09 | 45 min | t2 | Draft |
| CLERK-004-T12 | Add Folder to Queue on screen | Retired. Merged into CLERK-004-T11. | None. | CLERK-004-T11, CLERK-001-T09 | 30 min | t2 | Retired |

**Plan estimate:** Milestone 1 builds 7 open tasks of this map: CLERK-004-T01, CLERK-004-T02, CLERK-004-T05, CLERK-004-T06, CLERK-004-T07, CLERK-004-T08, CLERK-004-T09. They need 33 agent runs, at 3 runs for each task of `t0` to `t2` and 5 runs for each task of `t3` and `t4`. 2 open tasks build in milestone 2.

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Re-planned the Draft tasks under the adopted framework rules. Merged small tasks and removed retired requirements. Added the new requirements, and the `S` IDs in **Covers**. Retired CLERK-004-T03, CLERK-004-T04, and CLERK-004-T12. Done tasks did not change. | Necessity review of the feature, and the adopted task rules: larger low-risk tasks, and `S` IDs in the map. Owner approval: pending. |
| 2026-12-20 | Milestone 1 now holds only the core path of the feature. The other open tasks build in milestone 2. | The owner cut milestone 1 to the core path. Owner approval: 2026-12-20. |
