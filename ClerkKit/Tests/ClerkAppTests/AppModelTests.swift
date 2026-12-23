// needs: swift
// run: swift test --package-path ClerkKit --filter AppModelTests
//
// Acceptance tests of CLERK-006-T04-SUB3. Protected: the developer does not change this file.
// Covers CLERK-006-R02, CLERK-006-R04, CLERK-006-R06, CLERK-006-R20, CLERK-006-R23.

import ClerkApp
import ClerkEngine
import ClerkModel
import Foundation
import Testing

/// A fake engine that sends fixed events and ends with a fixed cause.
final class FakeRunEngine: RunEngine, @unchecked Sendable {
    let plan: RunPlan
    let events: [RunEvent]
    let cause: StopCause
    private let lock = NSLock()
    private var pauses = 0
    private var runs = 0

    init(plan: RunPlan, events: [RunEvent], cause: StopCause) {
        self.plan = plan
        self.events = events
        self.cause = cause
    }

    var pauseCount: Int { lock.withLock { pauses } }
    var runCount: Int { lock.withLock { runs } }

    func prepare() async -> RunPlan { plan }

    func run(onEvent: @escaping @Sendable (RunEvent) -> Void) async -> StopCause {
        lock.withLock { runs += 1 }
        for event in events {
            onEvent(event)
            await Task.yield()
        }
        return cause
    }

    func requestPause() async {
        lock.withLock { pauses += 1 }
    }
}

@MainActor
@Suite struct AppModelTests {

    private static let events: [RunEvent] = [
        .processing(fileName: "a.pdf", profileName: "Home"),
        .keptInPlace(fileName: "a.pdf", reason: "The PDF changed during the move."),
        .processing(fileName: "b.pdf", profileName: "Home"),
        .newCategory("Pets", profileName: "Home"),
        .keptInPlace(fileName: "b.pdf", reason: "x"),
    ]

    @Test func aRunAppliesEachEventInOrderThenStops() async {
        let engine = FakeRunEngine(plan: RunPlan(waiting: 2, banner: nil), events: Self.events, cause: .finished)
        let model = AppModel(engine: engine)

        await model.runOnce()

        #expect(engine.runCount == 1)
        #expect(model.status.processed == 2)
        #expect(model.status.needAttention == 2)
        #expect(model.status.waiting == 0)
        #expect(model.status.attentionFiles.map(\.fileName) == ["a.pdf", "b.pdf"])
        #expect(model.status.currentFile == nil)
        #expect(model.status.banner == nil)
        #expect(!model.isOn)
        #expect(!model.isPausing)
    }

    @Test func anErrorShowsItsBanner() async {
        let engine = FakeRunEngine(
            plan: RunPlan(waiting: 1, banner: nil), events: [], cause: .modelNotAvailable(modelName: "qwen3:8b"))
        let model = AppModel(engine: engine)

        await model.runOnce()

        #expect(model.status.banner == "qwen3:8b is not available. Check that it runs, then turn Start on.")
        #expect(!model.isOn)
    }

    @Test func aPlanBannerStaysWhenTheRunFinishes() async {
        let banner = "PDFiling Clerk cannot open the folders of Work. Choose the folders again in Settings."
        let engine = FakeRunEngine(plan: RunPlan(waiting: 0, banner: banner), events: [], cause: .finished)
        let model = AppModel(engine: engine)

        await model.runOnce()

        #expect(model.status.banner == banner)
    }

    @Test func startOnRunsAndStartOffAsksForAPause() async throws {
        let engine = FakeRunEngine(plan: RunPlan(waiting: 2, banner: nil), events: Self.events, cause: .paused)
        let model = AppModel(engine: engine)

        model.setStart(true)
        #expect(model.isOn)
        model.setStart(true)
        model.setStart(false)
        #expect(model.isPausing)

        for _ in 0..<200 where model.isOn {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(!model.isOn)
        #expect(!model.isPausing)
        #expect(engine.runCount == 1)
        #expect(engine.pauseCount == 1)
    }
}

/// A settings change while Start is on restarts the run once. Owner request, 2026-12-23.
@MainActor
@Suite struct AppModelRestartTests {

    private static func waitUntilOff(_ model: AppModel) async {
        for _ in 0..<200 where model.isOn {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    @Test func aSettingsChangeDuringARunRestartsItOnce() async {
        let engine = FakeRunEngine(plan: RunPlan(waiting: 0, banner: nil), events: [], cause: .paused)
        let model = AppModel(engine: engine)

        model.setStart(true)
        model.settingsChanged()
        #expect(model.isRestarting)
        await Self.waitUntilOff(model)

        #expect(engine.runCount == 2)
        #expect(engine.pauseCount == 1)
        #expect(!model.isRestarting)
    }

    @Test func aSettingsChangeWhileOffDoesNothing() async {
        let engine = FakeRunEngine(plan: RunPlan(waiting: 0, banner: nil), events: [], cause: .paused)
        let model = AppModel(engine: engine)

        model.settingsChanged()
        try? await Task.sleep(for: .milliseconds(50))

        #expect(engine.runCount == 0)
        #expect(engine.pauseCount == 0)
        #expect(!model.isRestarting)
    }

    @Test func turningStartOffCancelsTheRestart() async {
        let engine = FakeRunEngine(plan: RunPlan(waiting: 0, banner: nil), events: [], cause: .paused)
        let model = AppModel(engine: engine)

        model.setStart(true)
        model.settingsChanged()
        model.setStart(false)
        await Self.waitUntilOff(model)

        #expect(engine.runCount == 1)
        #expect(!model.isOn)
    }
}

/// Start loads the model before the first PDF, and releases it when Start turns off. Owner request, 2026-12-23.
@MainActor
@Suite struct AppModelModelMemoryTests {

    final class CountingEngine: RunEngine, @unchecked Sendable {
        private let lock = NSLock()
        private var steps: [String] = []
        var log: [String] { lock.withLock { steps } }
        private func note(_ step: String) { lock.withLock { steps.append(step) } }

        func prepare() async -> RunPlan { note("prepare"); return RunPlan(waiting: 0, banner: nil) }
        func run(onEvent: @escaping @Sendable (RunEvent) -> Void) async -> StopCause { note("run"); return .finished }
        func requestPause() async {}
        func loadModels() async { note("load") }
        func releaseModels() async { note("release") }
    }

    @Test func theModelIsLoadedBeforeTheRunAndReleasedAfterIt() async {
        let engine = CountingEngine()
        let model = AppModel(engine: engine)

        await model.runOnce()

        #expect(engine.log == ["prepare", "load", "run", "release"])
        #expect(!model.isLoadingModel)
    }
}
