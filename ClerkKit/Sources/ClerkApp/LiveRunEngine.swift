import ClerkClassify
import ClerkEngine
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
    private let lock = NSLock()
    private var session = FolderAccessSession()
    private var setup = RunSetup(profiles: [], ollamaAddresses: [:], needFolderAccess: [])
    private var controller: ProcessingController?
    private var keptInPlace = 0
    /// True when a pause was asked before or during the current run.
    private var pauseAsked = false

    /// Makes the engine for the container at `containerURL`.
    public init(containerURL: URL, watch: Bool = true) {
        self.containerURL = containerURL
        self.watch = watch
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
        
        let made = RunSetup.make(from: saved, open: newSession.open)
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
        
        let made = ProcessingController(containerURL: containerURL, holder: "app", pipelineFor: { profile, log in
            let client = OllamaClient(address: addresses[profile.scan.profileID] ?? fallback)
            let modelClient = OllamaModelClient(client: client, model: profile.modelName)
            let classifier = Classifier(client: modelClient)
            
            return FilingPipeline(
                preparation: TextPreparation(),
                classifier: classifier,
                log: log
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
        let cause = await made.run(profiles: current.profiles, watch: watch, refreshCategories: refresh, onEvent: { [weak self] event in
            switch event {
            case .newCategory(let name, let profileName):
                // CLERK-007-R11: the new category is saved at once, so Settings and the next run see it.
                Task { await CategorySync.saveNewCategory(name, profileName: profileName, containerURL: container) }
            case .keptInPlace:
                self?.lock.withLock { self?.keptInPlace += 1 }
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
                firstPages: profile.pipeline.firstPages
            )
        )
    }
}
