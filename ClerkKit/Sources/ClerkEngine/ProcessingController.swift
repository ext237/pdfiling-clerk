import ClerkClassify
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
}

/// Runs the engine over the enabled profiles, one PDF at a time.
/// CLERK-006-R03, R04, R26, R27, CLERK-004-R01, R10.
public actor ProcessingController {
    /// The App Group container, with `state.json` and `run.lock`.
    public let containerURL: URL
    /// The run lock holder name: `app`, `clerk`, or `background`.
    public let holder: String
    private let pipelineFor: @Sendable (RunProfile, FilingLog) -> FilingPipeline
    private var pauseRequested = false

    /// Makes a controller. `pipelineFor` makes the pipeline of a profile with its open log.
    public init(
        containerURL: URL,
        holder: String,
        pipelineFor: @escaping @Sendable (RunProfile, FilingLog) -> FilingPipeline
    ) {
        self.containerURL = containerURL
        self.holder = holder
        self.pipelineFor = pipelineFor
    }

    /// Asks the run to stop after the current PDF, and sets `state` to `pausing`. CLERK-006-R04.
    public func requestPause() {
    }

    /// Processes the PDFs of `profiles` until the queue is empty, a pause, or an error. Returns why it stopped.
    public func run(profiles: [RunProfile], onEvent: @Sendable (RunEvent) -> Void) async -> StopCause {
        .finished
    }
}
