import ClerkClassify
import ClerkEngine
import ClerkIndex
import ClerkModel
import ClerkStorage
import ClerkText
import Foundation

extension LiveRunEngine {
    /// Builds the processing controller and its filing pipelines.
    func makeController(
        addresses: [UUID: URL], fallback: URL, index: ArchiveIndex?, history: FilingHistory?, rules: RuleStore?
    ) -> ProcessingController {
        ProcessingController(containerURL: containerURL, holder: holder, history: history) { profile, log in
            let client = OllamaClient(address: addresses[profile.scan.profileID] ?? fallback)
            let modelClient = OllamaModelClient(client: client, model: profile.modelName)
            var pipeline = FilingPipeline(
                preparation: TextPreparation(), classifier: Classifier(client: modelClient), log: log,
                index: index, profileID: profile.scan.profileID, rules: rules)
            pipeline.qpdf = BundledQPDF.inApp()
            return pipeline
        }
    }

    /// Refreshes categories from settings so Finder changes are seen by the next PDF.
    func refreshCategories() -> @Sendable (RunProfile) async -> [FilingCategory]? {
        let container = containerURL
        return { profile in
            await CategorySync.saveFoundFolders(containerURL: container)
            guard let saved = try? SettingsReader(containerURL: container).profiles(),
                  let own = saved.first(where: { $0.profileID == profile.scan.profileID }) else { return nil }
            let owner = saved.first(where: { $0.profileID == own.linkedProfileID }) ?? own
            return CategoryScan.scan(archiveRoot: profile.scan.archiveRoot, categories: owner.ownSettings.categories,
                                     profileID: profile.scan.profileID, excluding: profile.scan.ingestFolder).categories
        }
    }

    /// Handles controller events and forwards every event to the caller.
    func eventHandler(
        onEvent: @escaping @Sendable (RunEvent) -> Void, idleIndexWork: IndexIdleWork?
    ) -> @Sendable (RunEvent) -> Void {
        let container = containerURL
        return { [weak self] event in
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
        }
    }
}
