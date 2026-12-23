import ClerkClassify
import ClerkEngine
import ClerkIndex
import ClerkModel
import ClerkStorage
import ClerkText
import Foundation

/// The real engine of the app: the saved profiles, the folders, Ollama, and the processing controller.
public final class LiveRunEngine: RunEngine, @unchecked Sendable {
    /// The App Group container.
    public let containerURL: URL
    /// True when a run keeps watching the ingest folders after the queue is empty, as the Start switch does.
    public let watch: Bool
    /// The run lock holder: `app`, `clerk` or `background`.
    public let holder: String
    /// True when the run reads the text of archived PDFs while no PDF waits.
    public let readsIdleText: Bool
    private let includes: @Sendable (Profile) -> Bool
    private let keepGoing: (@Sendable () async -> Bool)?
    private let lock = NSLock()
    private var session = FolderAccessSession()
    private var setup = RunSetup(profiles: [], ollamaAddresses: [:], needFolderAccess: [])
    private var controller: ProcessingController?
    private var keptInPlace = 0
    /// True when a pause was asked before or during the current run.
    private var pauseAsked = false
    /// The Ollama address and model of each model that `loadModels` loaded.
    private var loadedModels: [(address: URL, model: String)] = []

    /// Makes the engine for the container at `containerURL`.
    /// `includes` picks the saved profiles to run; `keepGoing` is asked before each PDF.
    public init(
        containerURL: URL, watch: Bool = true, holder: String = "app", readsIdleText: Bool = true,
        includes: @escaping @Sendable (Profile) -> Bool = { _ in true },
        keepGoing: (@Sendable () async -> Bool)? = nil
    ) {
        self.containerURL = containerURL
        self.watch = watch
        self.holder = holder
        self.readsIdleText = readsIdleText
        self.includes = includes
        self.keepGoing = keepGoing
    }

    /// Reads the saved profiles, opens their folders, adds the found folders, and counts the queue.
    public func prepare() async -> RunPlan {
        await CategorySync.saveFoundFolders(containerURL: containerURL)
        let saved = (try? SettingsReader(containerURL: containerURL).profiles()) ?? []
        let newSession = FolderAccessSession()
        
        lock.withLock {
            session.close()
            session = newSession
        }
        
        // Linked settings and other profiles' folders need every saved profile; only the included ones run.
        let included = Set(saved.filter(includes).map(\.profileID))
        let names = Set(saved.filter(includes).map(\.name))
        let all = RunSetup.make(from: saved, open: newSession.open)
        let made = RunSetup(
            profiles: all.profiles.filter { included.contains($0.scan.profileID) },
            ollamaAddresses: all.ollamaAddresses, needFolderAccess: all.needFolderAccess.filter(names.contains))
        let profiles = made.profiles.map(Self.withFoundFolders)
        
        let waiting = IntakeScan.scan(profiles.map(\.scan), skipPaths: [], now: Date()).count
        
        lock.withLock {
            setup = RunSetup(profiles: profiles, ollamaAddresses: made.ollamaAddresses, needFolderAccess: made.needFolderAccess)
        }
        
        return RunPlan(waiting: waiting, banner: Self.folderBanner(made.needFolderAccess))
    }

    /// Runs the profiles of the last `prepare` with a new processing controller, then closes the folders.
    public func run(onEvent: @escaping @Sendable (RunEvent) -> Void) async -> StopCause {
        let current = lock.withLock { setup }
        
        let addresses = current.ollamaAddresses
        guard let fallback = OllamaAddress.check("http://localhost:11434") else { return .noProfileEnabled }
        // CLERK-005-R01: the archive index in the container. Without it, PDFs are filed and not indexed.
        let index = try? ArchiveIndex(url: containerURL.appendingPathComponent(ArchiveIndex.fileName))
        let idleIndexWork = index.map { IndexIdleWork(index: $0) }

        // CLERK-009-R31: the Filing Log history in the container. Without it, the run keeps no history.
        let history = try? FilingHistory(url: containerURL.appendingPathComponent(FilingHistory.fileName))
        let made = ProcessingController(
            containerURL: containerURL, holder: holder, history: history, pipelineFor: { profile, log in
            let client = OllamaClient(address: addresses[profile.scan.profileID] ?? fallback)
            let modelClient = OllamaModelClient(client: client, model: profile.modelName)
            let classifier = Classifier(client: modelClient)
            
            return FilingPipeline(
                preparation: TextPreparation(),
                classifier: classifier,
                log: log,
                index: index,
                profileID: profile.scan.profileID
            )
        })
        
        let askedEarly = lock.withLock {
            controller = made
            return pauseAsked
        }
        if askedEarly {
            await made.requestPause()
        }
        
        let container = containerURL
        lock.withLock { keptInPlace = 0 }
        // CLERK-007-R34: folders made, renamed or deleted in Finder during a run reach the next PDF.
        let refresh: @Sendable (RunProfile) async -> [FilingCategory]? = { profile in
            await CategorySync.saveFoundFolders(containerURL: container)
            guard let saved = try? SettingsReader(containerURL: container).profiles(),
                  let own = saved.first(where: { $0.profileID == profile.scan.profileID }) else {
                return nil
            }
            let owner = saved.first(where: { $0.profileID == own.linkedProfileID }) ?? own
            return CategoryScan.scan(
                archiveRoot: profile.scan.archiveRoot, categories: owner.ownSettings.categories,
                profileID: profile.scan.profileID).categories
        }
        // CLERK-005-R02, R25: when no PDF waits, refresh the index once, then read the text of archived PDFs.
        let readsText = readsIdleText
        let idleWork: @Sendable ([RunProfile]) async -> Bool = { profiles in
            guard readsText else { return false }
            return await idleIndexWork?.runOne(profiles: profiles) ?? false
        }
        let cause = await made.run(
            profiles: current.profiles, watch: watch, refreshCategories: refresh, idleWork: idleWork,
            keepGoing: keepGoing,
            onEvent: { [weak self] event in
            switch event {
            case .newCategory(let name, let profileName):
                // CLERK-007-R11: the new category is saved at once, so Settings and the next run see it.
                Task { await CategorySync.saveNewCategory(name, profileName: profileName, containerURL: container) }
            case .keptInPlace:
                self?.lock.withLock { self?.keptInPlace += 1 }
            case .moved:
                idleIndexWork?.markChanged()
            default:
                break
            }
            onEvent(event)
        })
        
        lock.withLock {
            controller = nil
            pauseAsked = false
            session.close()
        }
        
        return cause
    }

    /// Counts the PDFs that wait in the ingest folders now, without the ones this run kept in place.
    /// PDFs dropped in during a run are counted.
    public func waitingCount() async -> Int? {
        let (profiles, kept) = lock.withLock { (setup.profiles, keptInPlace) }
        let queued = IntakeScan.scan(profiles.map(\.scan), skipPaths: [], now: Date()).count
        return max(0, queued - kept)
    }

    /// Loads the model of each profile of the last `prepare` into memory, so the first PDF does not wait for it.
    public func loadModels() async {
        let current = lock.withLock { setup }
        var models: [(address: URL, model: String)] = []
        for profile in current.profiles where !profile.modelName.isEmpty {
            guard let address = current.ollamaAddresses[profile.scan.profileID] ?? OllamaAddress.check("http://localhost:11434"),
                  !models.contains(where: { $0.address == address && $0.model == profile.modelName }) else {
                continue
            }
            models.append((address, profile.modelName))
        }
        lock.withLock { loadedModels = models }
        for entry in models {
            try? await OllamaClient(address: entry.address).loadModel(entry.model)
        }
    }

    /// Releases the models that `loadModels` loaded, so their memory goes back to the system.
    public func releaseModels() async {
        let models = lock.withLock {
            let list = loadedModels
            loadedModels = []
            return list
        }
        for entry in models {
            try? await OllamaClient(address: entry.address).unloadModel(entry.model)
        }
    }

    /// Asks the current controller to stop after the current PDF.
    public func requestPause() async {
        let ctrl = lock.withLock {
            pauseAsked = true
            return controller
        }
        await ctrl?.requestPause()
    }

    /// The text of the banner for profiles whose folders do not open, or nil when `names` is empty.
    public static func folderBanner(_ names: [String]) -> String? {
        guard !names.isEmpty else { return nil }
        return "PDFiling Clerk cannot open the folders of \(names.joined(separator: ", ")). Choose the folders again in Settings."
    }
    
    private static func withFoundFolders(_ profile: RunProfile) -> RunProfile {
        let found = CategoryScan.scan(archiveRoot: profile.scan.archiveRoot, categories: profile.pipeline.categories, profileID: profile.scan.profileID)
        return RunProfile(
            name: profile.name,
            modelName: profile.modelName,
            scan: profile.scan,
            pipeline: PipelineProfile(
                ingestFolder: profile.pipeline.ingestFolder,
                archiveRoot: profile.pipeline.archiveRoot,
                categories: found.categories,
                otherProfileFolders: profile.pipeline.otherProfileFolders,
                ocrPageLimit: profile.pipeline.ocrPageLimit,
                firstPages: profile.pipeline.firstPages,
                renameFiles: profile.pipeline.renameFiles
            )
        )
    }
}
