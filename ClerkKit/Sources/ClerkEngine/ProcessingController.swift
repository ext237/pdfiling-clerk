import ClerkClassify
import ClerkIndex
import ClerkModel
import ClerkStorage
import Foundation

/// One enabled profile, for a run.
public struct RunProfile: Sendable {
    /// The name of the profile, for banners.
    public let name: String
    /// The model, for the banner when it is not available.
    public let modelName: String
    /// The folders to scan.
    public let scan: ScanProfile
    /// The settings and folders of the pipeline.
    public let pipeline: PipelineProfile

    /// Makes a run profile.
    public init(name: String, modelName: String, scan: ScanProfile, pipeline: PipelineProfile) {
        self.name = name
        self.modelName = modelName
        self.scan = scan
        self.pipeline = pipeline
    }
}

/// Why a run stopped.
public enum StopCause: Equatable, Sendable {
    /// The queue is empty.
    case finished
    /// Start was turned off. The current PDF finished first.
    case paused
    /// No profile is enabled. Processing did not start. CLERK-006-R26.
    case noProfileEnabled
    /// Another run holds the run lock. Processing did not start. CLERK-006-R25.
    case lockHeld(RunLockHolder?)
    /// The log of this profile cannot be written. CLERK-004-R25.
    case logUnwritable(profileName: String)
    /// This model does not answer. CLERK-003-R20.
    case modelNotAvailable(modelName: String)
    /// The disk is full. CLERK-004-R35.
    case diskFull
}

/// What a run reports while it works.
public enum RunEvent: Equatable, Sendable {
    /// The run starts this PDF. CLERK-006-R06.
    case processing(fileName: String, profileName: String)
    /// The PDF went to its place.
    case moved(PipelineResult, profileName: String)
    /// The PDF stays in the ingest folder until the next run. CLERK-004-R34.
    case keptInPlace(fileName: String, reason: String)
    /// The profile has a new category, checked. The caller saves it. CLERK-007-R11.
    case newCategory(String, profileName: String)
    /// No PDF waits. A watching run looks again every `watchInterval`. CLERK-006 states: Start stays on.
    case idle
}

/// Runs the engine over the enabled profiles, one PDF at a time.
/// CLERK-006-R03, R04, R26, R27, CLERK-004-R01, R10.
public actor ProcessingController {
    /// The App Group container, with `state.json` and `run.lock`.
    public let containerURL: URL
    /// The run lock holder name: `app`, `clerk`, or `background`.
    public let holder: String
    /// Builds a filing pipeline for a profile and its open log.
    let pipelineFor: @Sendable (RunProfile, FilingLog) -> FilingPipeline
    /// The Filing Log history, or nil to keep none. CLERK-009-R31.
    /// Stores optional filing history entries.
    let history: FilingHistory?
    /// Indicates that the current run should stop after its current PDF.
    var pauseRequested = false

    /// Makes a controller. `pipelineFor` makes the pipeline of a profile with its open log.
    public init(
        containerURL: URL,
        holder: String,
        history: FilingHistory? = nil,
        pipelineFor: @escaping @Sendable (RunProfile, FilingLog) -> FilingPipeline
    ) {
        self.containerURL = containerURL
        self.holder = holder
        self.history = history
        self.pipelineFor = pipelineFor
    }

    /// Asks the run to stop after the current PDF, and sets `state` to `pausing`. CLERK-006-R04.
    public func requestPause() {
        pauseRequested = true
        setState(.pausing)
    }

    /// Saves `state` in `state.json`, and keeps the other values.
    func setState(_ state: ProcessingState) {
        let shared = SharedState(containerURL: containerURL)
        var values = shared.read()
        values.state = state
        try? shared.write(values)
    }

    /// How long a watching run waits before it looks for new PDFs again.
    public static let watchInterval: Duration = .seconds(1)

    /// Runs the profiles until the queue is empty, or, when `watch` is true, until a pause or an error.
    /// `refreshCategories` gives the current categories of a profile before each PDF, or nil to keep them. CLERK-007-R34.
    /// `keepGoing` is asked before each PDF; false stops the run as a pause.
    /// `idleWork` runs when no PDF waits, one small job at a time, and returns false when it has nothing to do. CLERK-005-R25.
    public func run(
        profiles: [RunProfile],
        watch: Bool = false,
        refreshCategories: (@Sendable (RunProfile) async -> [FilingCategory]?)? = nil,
        idleWork: (@Sendable ([RunProfile]) async -> Bool)? = nil,
        keepGoing: (@Sendable () async -> Bool)? = nil,
        onEvent: @Sendable (RunEvent) -> Void
    ) async -> StopCause {
        defer { pauseRequested = false }
        guard !profiles.isEmpty else {
            return .noProfileEnabled
        }
        let lock = RunLock(containerURL: containerURL)
        do {
            _ = try lock.acquire(holder: holder)
        } catch RunLockError.held(let found) {
            return .lockHeld(found)
        } catch {
            return .lockHeld(nil)
        }
        defer { lock.release() }
        return await runWithLock(
            profiles: profiles, watch: watch, refreshCategories: refreshCategories,
            idleWork: idleWork, keepGoing: keepGoing, onEvent: onEvent)
    }
}
