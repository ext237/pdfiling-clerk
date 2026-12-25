import ClerkEngine
import Foundation
import Observation

/// What the app model needs before a run.
public struct RunPlan: Equatable, Sendable {
    /// The PDFs that wait in the queue.
    public let waiting: Int
    /// A banner to show before the run, such as the profiles whose folders do not open, or nil.
    public let banner: String?

    public init(waiting: Int, banner: String?) {
        self.waiting = waiting
        self.banner = banner
    }
}

/// The engine that the app model drives. `LiveRunEngine` is the real one; tests use a fake.
public protocol RunEngine: Sendable {
    /// Reads the saved profiles and counts the queue.
    func prepare() async -> RunPlan
    /// Runs until the queue is empty, a pause, or an error, and sends each event to `onEvent` in order.
    func run(onEvent: @escaping @Sendable (RunEvent) -> Void) async -> StopCause
    /// Asks the run to stop after the current PDF.
    func requestPause() async
    /// Counts the PDFs that wait now, with the ones dropped in during the run.
    func waitingCount() async -> Int?
    /// Loads the models of the last `prepare` into memory.
    func loadModels() async
    /// Releases the models that `loadModels` or a run loaded.
    func releaseModels() async
}

extension RunEngine {
    /// Counts the PDFs that wait now, or nil when the engine cannot count them during a run.
    public func waitingCount() async -> Int? {
        nil
    }

    /// Loads nothing: an engine with no model.
    public func loadModels() async {}

    /// Releases nothing: an engine with no model.
    public func releaseModels() async {}
}

/// The state of the main window. CLERK-006-R02, R04, R23.
@MainActor
@Observable
public final class AppModel {
    /// What the window shows about the current or last run.
    public private(set) var status = RunStatus()
    /// True while a run is on. The Start switch shows it.
    public private(set) var isOn = false
    /// True after Start was turned off, until the current PDF finishes.
    public private(set) var isPausing = false
    /// True while Start waits for the model to load, before the first PDF.
    public private(set) var isLoadingModel = false
    /// True when Settings changed during a run: the run stops after the current PDF and starts again.
    public private(set) var isRestarting = false

    private let engine: any RunEngine

    /// Makes the model with `engine`.
    public init(engine: any RunEngine) {
        self.engine = engine
    }

    /// Turns Start on or off. Returns at once; the run goes on in a task.
    public func setStart(_ on: Bool) {
        if on {
            if isOn { return } // Already running, do nothing
            isOn = true
            Task {
                await self.runOnce()
            }
        } else {
            isRestarting = false
            if !isOn || isPausing { return } // Not running or already pausing, do nothing
            isPausing = true
            Task {
                await self.engine.requestPause()
            }
        }
    }

    /// True when Start was on as Settings opened, so closing Settings turns it on again.
    private var resumeAfterSettings = false

    /// Settings opened: Start turns off, and turns on again when Settings closes if it was on.
    public func settingsOpened() {
        resumeAfterSettings = isOn && !isPausing
        setStart(false)
    }

    /// Settings closed: Start turns on again when it was on as Settings opened.
    public func settingsClosed() {
        guard resumeAfterSettings else { return }
        resumeAfterSettings = false
        if isOn && isPausing {
            // The pause has not ended yet: start a new run with the new settings when it does.
            isPausing = false
            isRestarting = true
        } else {
            setStart(true)
        }
    }

    /// Restarts a run that is on, so it reads the changed settings. A run that is off stays off.
    public func settingsChanged() {
        guard isOn, !isPausing, !isRestarting else { return }
        isRestarting = true
        Task {
            await self.engine.requestPause()
        }
    }

    /// Runs one whole run: prepare, run, stop. `setStart(true)` calls it in a task; tests await it.
    public func runOnce() async {
        var cause = await runOneRun(fresh: true)
        // A settings change asked for a pause; start again with the new settings.
        while isRestarting && cause == .paused {
            isRestarting = false
            cause = await runOneRun(fresh: false)
        }
        isRestarting = false
        isOn = false
        isPausing = false
        // Give the memory of the model back to the system while Start is off.
        await engine.releaseModels()
    }

    /// Releases the models before the app quits. Waits at most 2 seconds.
    nonisolated public func releaseModelsBeforeQuit() {
        let engine = self.engine
        let done = DispatchSemaphore(value: 0)
        Task.detached {
            await engine.releaseModels()
            done.signal()
        }
        _ = done.wait(timeout: .now() + 2)
    }

    /// Runs once. A fresh run clears the counts; a restart after a settings change keeps them.
    private func runOneRun(fresh: Bool) async -> StopCause {
        isOn = true
        isPausing = false

        let plan = await engine.prepare()
        if fresh {
            status.start(waiting: plan.waiting)
        } else {
            status.waiting = plan.waiting
        }
        status.banner = plan.banner
        if fresh {
            isLoadingModel = true
            await engine.loadModels()
            isLoadingModel = false
        }

        let (stream, continuation) = AsyncStream.makeStream(of: RunEvent.self)

        let engine = self.engine
        let runTask = Task.detached {
            let cause = await engine.run(onEvent: { continuation.yield($0) })
            continuation.finish()
            return cause
        }

        for await event in stream {
            status.apply(event)
            switch event {
            case .processing, .moved, .keptInPlace:
                if let count = await engine.waitingCount() {
                    status.waiting = count
                }
            default:
                break
            }
        }

        let cause = await runTask.value
        status.stop(cause)
        if status.banner == nil {
            status.banner = plan.banner
        }
        return cause
    }
}
