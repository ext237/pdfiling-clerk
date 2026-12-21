# CLERK-011-TASKS: Command-line tool and background watching

The task map for the feature, in build order.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Feature:** [CLERK-011-FEATURE.md](CLERK-011-FEATURE.md)

**Milestone:** 2. Re-plan the Draft rows of this map with the adopted task rules before the first task file of the feature. Exception: CLERK-011-T02 builds in milestone 1, because Start (CLERK-006-R03) and the category locks (CLERK-007-R21) use the run lock.

## Project facts

- Source folders: `ClerkKit/Sources/<component>/`, as in `docs/project/architecture.md`.
- Test command for `ClerkKit`: `swift test --package-path ClerkKit`. It works with the Command Line Tools and Swift Testing.
- App folder: `App/PDFilingClerk/`. App tasks need Xcode. Xcode 27.3 is installed on the build Mac (preflight, 2026-12-20).
- Test command for app tasks: `xcodebuild test -project App/PDFilingClerk.xcodeproj -scheme PDFilingClerk`.
- Main component: `clerk`.
- A **Depends on** cell can name a task of another feature. Build that task first.
- Read these sections of `docs/project/architecture.md` before you start: "Build layout", "Shared state and locks". They give all the rules of the decision records.

## Tasks

| Task | Title | Result | Covers | Depends on | Estimate | Tier | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CLERK-011-T01 | Commands and exit codes | `clerk --help` lists the commands and the exit codes. A wrong option exits with code 1. | CLERK-011-R19, CLERK-011-R24 | CLERK-001-T01 | 30 min | t0 | Done |
| CLERK-011-T02 | Run lock | Only one process holds `run.lock`. A second run gets the holder. A lock of a stopped process is free, and recovery runs. Builds in milestone 1. | CLERK-011-R16, CLERK-011-R17, CLERK-011-R30 | CLERK-006-T01 | 60 min | t4 | Draft |
| CLERK-011-T03 | Manual run | `clerk run` files the PDFs of enabled profiles until the queues are empty, prints a summary, and adds Recent Activity rows. | CLERK-011-R20, CLERK-011-R22, CLERK-011-R27 | CLERK-011-T02, CLERK-004-T07 | 60 min | t3 | Draft |
| CLERK-011-T04 | Scheduled check | `clerk scheduled-check` exits at once when idle, when the app is off, or when locked. Otherwise it files and re-checks before each PDF. | CLERK-011-R09, CLERK-011-R10, CLERK-011-R11, CLERK-011-R12, CLERK-011-R13, CLERK-011-R14, CLERK-011-R15, CLERK-011-R18, CLERK-011-R29 | CLERK-011-T03 | 60 min | t4 | Draft |
| CLERK-011-T05 | Resume, status, and connection | `resume` continues the last run, `status` prints the state and counts, and `check-connection` tests each profile. | CLERK-011-R21, CLERK-011-R31, CLERK-011-R32 | CLERK-011-T03 | 45 min | t2 | Draft |
| CLERK-011-T06 | Locks, output, and access | The tool refuses runs during an undo, never prints a key or document text, and opens only saved folders. | CLERK-011-R23, CLERK-011-R25, CLERK-011-R26 | CLERK-011-T03, CLERK-009-T06 | 45 min | t3 | Draft |
| CLERK-011-T07 | Background job | The first watch checkbox registers the LaunchAgent. The last one removes it after the current PDF. The interval is 30 to 3,600 seconds. | CLERK-011-R03, CLERK-011-R04, CLERK-011-R05, CLERK-011-R06, CLERK-011-R08, CLERK-011-R28 | CLERK-011-T04, CLERK-006-T04 | 60 min | t3 | Draft |
| CLERK-011-T08 | Watch setting on screen | Each profile shows the watch checkbox, its text, and the job state with the next step. | CLERK-011-R01, CLERK-011-R02, CLERK-011-R07 | CLERK-011-T07 | 45 min | t2 | Draft |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Marked the map for milestone 2. Removed retired requirements from **Covers**. | The scope baseline in PROJECT.md puts this feature in milestone 2. Necessity review of the feature. Owner approval: pending. |
