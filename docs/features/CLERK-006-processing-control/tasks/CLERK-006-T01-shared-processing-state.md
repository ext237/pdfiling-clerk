# CLERK-006-T01: Shared processing state

**Status:** Ready
**Feature:** [CLERK-006](../CLERK-006-FEATURE.md)
**Covers:** CLERK-006-R01, CLERK-006-R09
**Files:** `ClerkKit/Sources/ClerkStorage/SharedState.swift`
**Tests:** `missingOrDamagedFileGivesInitialValues`, `valuesRoundTripWithTheirKeys`, `appOpenAndCloseSetTheState`

## Goal

`SharedState` reads and writes `state.json` in the container, so the app and `clerk` see the same `state`, `app_running` and `app_process_id`.

## Current state

`SharedState.swift` has `ProcessingState`, `SharedStateValues` (with its `CodingKeys` and `initial`), and `SharedState` with `fileName`, `fileURL`, `init`, and stubs `read`, `write`, `appOpened`, `appClosed` and `isAppRunning`. Keep the names, the signatures and the doc comments.

## Changes

1. `read()`: `guard let data = try? Data(contentsOf: fileURL), let values = try? JSONDecoder().decode(SharedStateValues.self, from: data) else { return .initial }`. Return `values`.
2. `write(_:)`: encode with a `JSONEncoder` with `outputFormatting = [.sortedKeys]`, then `try data.write(to: fileURL, options: .atomic)`.
3. `appOpened(processID:)`: `var values = read()`; set `state = .off`, `appRunning = true`, `appProcessID = processID`; `try write(values)`.
4. `appClosed()`: `var values = read()`; set `state = .off`, `appRunning = false`, `appProcessID = nil`; `try write(values)`.
5. `isAppRunning()`: `let values = read()`. Return false unless `values.appRunning` and `values.appProcessID` is not nil. Then `kill(processID, 0) == 0 || errno == EPERM`.

The App Group identifier, and `ContainerLocation`, come with the app target in CLERK-006-T04. Until then each caller gives the container URL.

## Done when

The three tests in `SharedStateTests` pass, and no test that passed before fails.
