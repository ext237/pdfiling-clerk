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
        #expect(model.status.newFolders == ["Pets"])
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
