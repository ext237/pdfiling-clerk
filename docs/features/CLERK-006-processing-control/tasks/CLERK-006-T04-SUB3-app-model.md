# CLERK-006-T04-SUB3: App model

**Status:** Ready
**Parent:** [CLERK-006-T04](CLERK-006-T04-main-window.md)
**Files:** `ClerkKit/Sources/ClerkApp/AppModel.swift`
**Tests:** `aRunAppliesEachEventInOrderThenStops`, `anErrorShowsItsBanner`, `aPlanBannerStaysWhenTheRunFinishes`, `startOnRunsAndStartOffAsksForAPause`

## Goal

`AppModel` drives one run from the Start switch, and keeps `status` up to date in the order of the events, on the main actor.

## Current state

- `AppModel.swift` has `RunPlan`, the `RunEngine` protocol, and `AppModel` with stub `setStart(_:)` and `runOnce()`. Keep the names, the signatures and the doc comments. `AppModel` is `@MainActor` and `@Observable`.
- `RunStatus` works: `start(waiting:)`, `apply(_:)`, `stop(_:)`, and the property `banner`.

## Changes

1. `runOnce()`, in order:
    1. `isOn = true`, `isPausing = false`.
    2. `let plan = await engine.prepare()`. `status.start(waiting: plan.waiting)`, then `status.banner = plan.banner`.
    3. `let (stream, continuation) = AsyncStream.makeStream(of: RunEvent.self)`.
    4. `let engine = self.engine`, then `let runTask = Task.detached { let cause = await engine.run(onEvent: { continuation.yield($0) }); continuation.finish(); return cause }`.
    5. `for await event in stream { status.apply(event) }`.
    6. `let cause = await runTask.value`. `status.stop(cause)`. When `status.banner == nil`, set `status.banner = plan.banner`.
    7. `isOn = false`, `isPausing = false`.
2. `setStart(_ on: Bool)`:
    - `on == true`: when `isOn` is already true, return. Else `isOn = true`, then `Task { await self.runOnce() }`.
    - `on == false`: when `isOn` is false or `isPausing` is true, return. Else `isPausing = true`, then `Task { await self.engine.requestPause() }`.

## Done when

The 4 tests in `AppModelTests` pass, and no test that passed before fails.
