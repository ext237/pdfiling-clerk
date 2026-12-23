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
| CLERK-011-T02 | Run lock | Only one process holds `run.lock`. A second run gets the holder. A lock of a stopped process is free, and recovery runs. Builds in milestone 1. | CLERK-011-R16, CLERK-011-R17, CLERK-011-R30 | CLERK-006-T01 | 60 min | t4 | Done |
| CLERK-011-T03 | Command-line arguments | `run`, `run --profile <name>`, `status`, `check-connection` and the hidden `scheduled-check` are read; a window launch is told apart from a command launch. | CLERK-011-R19, CLERK-011-R24 | CLERK-011-T01 | 30 min | coder | Ready |
| CLERK-011-T04 | Scheduled check rules | A check skips when the app is open and off, when the run lock is held, when no profile watches, or when no PDF waits. Stop causes map to exit codes. | CLERK-011-R09, CLERK-011-R10, CLERK-011-R11, CLERK-011-R12, CLERK-011-R24 | CLERK-011-T03 | 30 min | coder | Ready |
| CLERK-011-T05 | Commands | The app's own program runs the commands, so it opens the saved folders as the app does. `run` files until the queues are empty and prints a summary; `status` and `check-connection` print the state and the model of each profile; a check verifies again before each PDF. | CLERK-011-R13, CLERK-011-R14, CLERK-011-R15, CLERK-011-R16, CLERK-011-R17, CLERK-011-R18, CLERK-011-R20, CLERK-011-R21, CLERK-011-R22, CLERK-011-R25, CLERK-011-R26, CLERK-011-R27, CLERK-011-R29, CLERK-011-R30, CLERK-011-R32 | CLERK-011-T04 | 60 min | supervisor | Ready |
| CLERK-011-T06 | Background job and watch checkbox | Each profile has the watch checkbox and its text. The first checked box installs the LaunchAgent (every 60 seconds); the last one removes it. The next step shows for approval and errors. | CLERK-011-R01, CLERK-011-R02, CLERK-011-R03, CLERK-011-R04, CLERK-011-R05, CLERK-011-R06, CLERK-011-R07, CLERK-011-R08 | CLERK-011-T05 | 60 min | supervisor | Ready |
| CLERK-011-T07 | Check interval | Settings sets the interval from 30 to 3,600 seconds; the text says "about every [interval]". | CLERK-011-R28 | CLERK-011-T06 | 30 min | coder | Draft |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Marked the map for milestone 2. Removed retired requirements from **Covers**. | The scope baseline in PROJECT.md puts this feature in milestone 2. Necessity review of the feature. Owner approval: pending. |
| 2026-12-23 | Re-planned T03 to T07. The commands run in the app's own program, not in a separate tool. Retired R23 (undo lock) and R31 (`resume`). The Filing Log covers R27. Exit codes renumbered (3 model, 4 folder or log). | The app's folder bookmarks open only in the app's program. Undo was removed (owner, 2026-12-23), and a run files until the queues are empty, so `run` again continues a stopped run. |
