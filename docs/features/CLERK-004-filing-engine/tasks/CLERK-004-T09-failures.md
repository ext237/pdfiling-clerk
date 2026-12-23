# CLERK-004-T09: Failures

**Status:** Done
**Feature:** [CLERK-004](../CLERK-004-FEATURE.md)
**Covers:** CLERK-004-R25, CLERK-004-R34, CLERK-004-R35

## Goal

An unwritable log stops each change. A file error keeps the source and logs `error`. A full disk turns processing off.

## Built by

No code of its own. The rules are built and tested in:

- [CLERK-004-T08](CLERK-004-T08-staged-move.md): `StagedMove` throws `logUnwritable` before any change when the log cannot be written; on a failed file step it removes the staged copy, keeps the source, logs `error`, and throws `fileStep` or `diskFull` (`StagedMoveTests`).
- [CLERK-006-T02](../../CLERK-006-processing-control/tasks/CLERK-006-T02-processing-controller.md): the run stops with `logUnwritable` or `diskFull`, and skips a PDF with a file error until the next run (`ProcessingControllerTests`).

The loss of folder access during a run (the second half of CLERK-004-R35) comes with the access check of CLERK-001-T04 in milestone 2.
