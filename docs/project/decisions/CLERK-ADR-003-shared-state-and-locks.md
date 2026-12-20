# CLERK-ADR-003: Shared state and locks in an App Group container

The app, `clerk`, and the background check share settings, state, and locks through files in one App Group container.

**Status:** Accepted
**Accepted by:** ext237, 2026-12-19
**Replaces:** None.
**Replaced by:** None.
**Stated in:** [architecture.md](../architecture.md), "Shared state and locks"

## Problem

Three processes share the processing state, the run lock, the undo lock, the holds, and the settings (CLERK-006, CLERK-009, CLERK-011). Each sandboxed process has its own container, so they need one shared place. A lock must also end when its process stops, so that a crash does not block each later run (CLERK-011-R17).

## Options

### Option 1: An App Group container, with JSON files for state and `flock` lock files

- Gains: Each process of the same team can read and write it. The system releases a `flock` lock when its process stops, so a crash frees the lock. No server process.
- Costs: Writes must be atomic: write a temporary file, then rename it.

### Option 2: An XPC service that holds the state

- Gains: One owner of the state.
- Costs: The service must run for each check. More code, and a new process to sign and test.

### Option 3: `UserDefaults` with an app group suite

- Gains: A simple API.
- Costs: No lock, and no atomic update of more than one value.

## Decision

Option 1. The `flock` locks match the requirement that a lock ends with its process. A test can read each state file directly.

## Effects

| Area | Effect |
| --- | --- |
| Security | Only processes signed by the same team can open the container. The files hold no key. |
| Performance | None. Each check reads two small files (CLERK-N02). |
| Operations | The App Group identifier is in the entitlements of each executable. |
| Accessibility | None |

## Going back

Move the state into an XPC service. The `SharedState`, `RunLock`, and `UndoLock` interfaces stay the same. Cost: about two days.

## Links

- Requirements: CLERK-006-R09, CLERK-006-R27, CLERK-009-R16, CLERK-009-R17, CLERK-011-R16, CLERK-011-R17, CLERK-011-R26.
- Tests: CLERK-011-Q05, CLERK-011-Q07, CLERK-011-S03.
- Discussion: None.
