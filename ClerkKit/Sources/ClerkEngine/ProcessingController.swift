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
    private let pipelineFor: @Sendable (RunProfile, FilingLog) -> FilingPipeline
    /// The Filing Log history, or nil to keep none. CLERK-009-R31.
    private let history: FilingHistory?
    private var pauseRequested = false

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
    private func setState(_ state: ProcessingState) {
        let shared = SharedState(containerURL: containerURL)
        var values = shared.read()
        values.state = state
        try? shared.write(values)
    }

    /// Processes the PDFs of `profiles` until the queue is empty, a pause, or an error. Returns why it stopped.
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
        // A pause asked before the run began is kept; the next run starts clear.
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
        setState(.on)
        defer { setState(.off) }

        var logs: [UUID: FilingLog] = [:]
        defer { logs.values.forEach { $0.close() } }
        for profile in profiles {
            do {
                let url = try FilingLog.containerLog(containerURL: containerURL, profileID: profile.scan.profileID)
                logs[profile.scan.profileID] = try FilingLog(fileURL: url)
            } catch {
                return .logUnwritable(profileName: profile.name)
            }
        }

        var current = profiles
        var skipped: Set<String> = []
        var idle = false
        while true {
            if pauseRequested || Task.isCancelled {
                return .paused
            }
            let queue = IntakeScan.scan(current.map(\.scan), skipPaths: skipped, now: Date())
            guard let next = queue.first,
                  let index = current.firstIndex(where: { $0.scan.profileID == next.profileID }),
                  let log = logs[next.profileID] else {
                if watch, !idle {
                    idle = true
                    onEvent(.idle)
                }
                if let idleWork, await idleWork(current) {
                    continue
                }
                guard watch else {
                    return .finished
                }
                try? await Task.sleep(for: Self.watchInterval)
                continue
            }
            idle = false
            // CLERK-011-R14, R29: a scheduled check verifies again before each PDF.
            if let keepGoing, await !keepGoing() {
                return .paused
            }
            if let refreshCategories, let categories = await refreshCategories(current[index]) {
                current[index] = Self.replacing(categories: categories, in: current[index])
            }
            if let cause = await processOne(
                next.url, profileAt: index, in: &current, log: log, skipped: &skipped, onEvent: onEvent) {
                return cause
            }
        }
    }

    /// Processes one PDF with the profile at `index`, and sends its events.
    /// Returns why the run must stop, or nil to go on with the next PDF.
    private func processOne(
        _ pdf: URL,
        profileAt index: Int,
        in profiles: inout [RunProfile],
        log: FilingLog,
        skipped: inout Set<String>,
        onEvent: @Sendable (RunEvent) -> Void
    ) async -> StopCause? {
        let profile = profiles[index]
        onEvent(.processing(fileName: pdf.lastPathComponent, profileName: profile.name))

        do {
            let result = try await pipelineFor(profile, log).process(pdf, profile: profile.pipeline)
            try? history?.add(HistoryEntry.moved(from: pdf, result: result, profile: profile, now: Date()))
            onEvent(.moved(result, profileName: profile.name))
            if let newName = result.newCategory {
                onEvent(.newCategory(newName, profileName: profile.name))
                profiles[index] = Self.adding(newName, to: profile)
            }
            return nil
        } catch StagedMoveError.logUnwritable {
            return .logUnwritable(profileName: profile.name)
        } catch StagedMoveError.diskFull {
            return .diskFull
        } catch StagedMoveError.fileStep(let reason) {
            onEvent(.keptInPlace(fileName: pdf.lastPathComponent, reason: reason))
            skipped.insert(pdf.path)
            return nil
        } catch StagedMoveError.sourceChanged {
            onEvent(.keptInPlace(fileName: pdf.lastPathComponent, reason: "The PDF changed during the move."))
            skipped.insert(pdf.path)
            return nil
        } catch is OllamaError {
            return .modelNotAvailable(modelName: profile.modelName)
        } catch {
            onEvent(.keptInPlace(fileName: pdf.lastPathComponent, reason: "The PDF could not be processed."))
            skipped.insert(pdf.path)
            return nil
        }
    }

    /// Returns `profile` with `name` added to its categories, checked, as a category from the model.
    private static func replacing(categories: [FilingCategory], in profile: RunProfile) -> RunProfile {
        let old = profile.pipeline
        let pipeline = PipelineProfile(
            ingestFolder: old.ingestFolder, archiveRoot: old.archiveRoot, categories: categories,
            otherProfileFolders: old.otherProfileFolders, ocrPageLimit: old.ocrPageLimit, firstPages: old.firstPages,
            renameFiles: old.renameFiles)
        return RunProfile(name: profile.name, modelName: profile.modelName, scan: profile.scan, pipeline: pipeline)
    }

    private static func adding(_ name: String, to profile: RunProfile) -> RunProfile {
        let category = FilingCategory(
            id: UUID(), profileID: profile.scan.profileID, name: name, checked: true, removed: false, source: .model)
        let old = profile.pipeline
        let pipeline = PipelineProfile(
            ingestFolder: old.ingestFolder, archiveRoot: old.archiveRoot, categories: old.categories + [category],
            otherProfileFolders: old.otherProfileFolders, ocrPageLimit: old.ocrPageLimit, firstPages: old.firstPages,
            renameFiles: old.renameFiles)
        return RunProfile(name: profile.name, modelName: profile.modelName, scan: profile.scan, pipeline: pipeline)
    }
}
