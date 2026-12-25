import ClerkClassify
import ClerkEngine
import ClerkModel
import ClerkStorage
import Foundation
import Observation

/// The state of the Settings window: the profiles and their actions. CLERK-001-R01, R12, R19.
@MainActor
@Observable
public final class SettingsModel {
    /// The saved profiles, in the order of the file.
    public internal(set) var profiles: [Profile] = []
    /// The models installed in Ollama for the selected profile, sorted.
    public private(set) var installedModels: [String] = []
    /// The status line of Settings > Model, or nil before the first check. CLERK-013-R03.
    public private(set) var ollamaStatus: String?
    /// The Ollama address of the selected profile: its own, or that of the profile it is linked to. CLERK-013-R05.
    public private(set) var ollamaAddress = "http://localhost:11434"
    /// The message of the last action that failed, or nil.
    public var errorMessage: String?
    /// True while a new profile is being made. It stays while other Settings pages are shown, and ends when
    /// the Settings window closes. CLERK-001-R02.
    public var isAddingProfile = false
    /// The values of the profile being made.
    public var newProfile = NewProfileDraft()
    /// True while the New Profile sheet is open: it shows `errorMessage` itself.
    public var showsErrorsInline = false
    /// The state of the background job after the last change of a watch setting. CLERK-011-R07.
    public internal(set) var jobState: BackgroundJobState = .notInstalled

    let store: SettingsStore
    let containerURL: URL
    let bookmarks = FolderBookmarks()
    let jobControl: BackgroundJobControl
    private let listModels: @Sendable (URL) async -> [String]?

    /// Makes the model for the settings in `containerURL`. `listModels` lists the models at an Ollama address,
    /// or gives nil when Ollama does not answer.
    public init(
        containerURL: URL,
        listModels: @escaping @Sendable (URL) async -> [String]? = { address in
            try? await OllamaClient(address: address).installedModels()
        },
        jobControl: BackgroundJobControl = .live
    ) {
        self.jobControl = jobControl
        store = SettingsStore(containerURL: containerURL)
        self.containerURL = containerURL
        self.listModels = listModels
    }

    /// Runs `action`, then reads the saved profiles. Sets `errorMessage`. Returns true when the action passed.
    /// A `FolderBookmarkError` is reported as `folderBookmarkFailed`.
    @discardableResult
    func perform(_ action: () async throws -> Void) async -> Bool {
        do {
            try await action()
            profiles = await store.profiles
            errorMessage = nil
            return true
        } catch let error as SettingsStoreError {
            errorMessage = Self.message(for: error)
        } catch let error as FolderActionError {
            errorMessage = Self.message(for: error)
        } catch let error as FolderBookmarkError {
            errorMessage = Self.message(for: .folderBookmarkFailed(error))
        } catch {
            errorMessage = "The settings cannot be saved."
        }
        return false
    }

    /// Reads the saved profiles.
    public func load() async {
        // CLERK-007-R19: folders added in an archive root since the last look become categories.
        await CategorySync.saveFoundFolders(containerURL: containerURL)
        await perform { try await store.load() }
    }

    /// Adds a profile with two folders from the folder picker. Returns true when it was saved.
    public func addProfile(name: String, ingest: URL, archive: URL) async -> Bool {
        return await perform {
            let startedIngest = ingest.startAccessingSecurityScopedResource()
            defer { if startedIngest { ingest.stopAccessingSecurityScopedResource() } }

            let startedArchive = archive.startAccessingSecurityScopedResource()
            defer { if startedArchive { archive.stopAccessingSecurityScopedResource() } }

            let ingestRef = try bookmarks.folderRef(for: ingest)
            let archiveRef = try bookmarks.folderRef(for: archive)
            _ = try await store.addProfile(ProfileDraft(name: name, ingestFolder: ingestRef, archiveRoot: archiveRef, linkedProfileID: nil))
        }
    }

    /// Renames a profile.
    public func rename(_ id: UUID, to name: String) async {
        await perform { _ = try await store.renameProfile(id: id, to: name) }
    }

    /// Enables or disables a profile.
    public func setEnabled(_ id: UUID, _ enabled: Bool) async {
        await perform { _ = try await store.setEnabled(id: id, to: enabled, using: bookmarks) }
        syncBackgroundJob()
    }

    /// Removes a profile. The caller asked for confirmation first. CLERK-001-R16.
    public func remove(_ id: UUID) async {
        await perform { try await store.removeProfile(id: id) }
        syncBackgroundJob()
    }

    /// Links a profile to `source`, or turns the link off when `source` is nil. CLERK-001-R12.
    public func setLink(_ id: UUID, to source: UUID?) async {
        await perform { _ = try await store.setLink(profileID: id, to: source) }
    }

    /// Saves a folder from the folder picker for one folder of a profile. CLERK-001-R19.
    public func chooseFolder(_ id: UUID, _ folder: ProfileFolder, url: URL) async {
        await perform {
            let started = url.startAccessingSecurityScopedResource()
            defer { if started { url.stopAccessingSecurityScopedResource() } }

            _ = try await store.chooseFolder(id: id, folder: folder, url: url, using: bookmarks)
        }
    }

    /// Saves the Ollama model of a profile that has no link.
    public func setModel(_ id: UUID, to model: String?) async {
        await perform {
            guard let profile = profiles.first(where: { $0.profileID == id }) else { throw SettingsStoreError.profileNotFound(id) }
            var settings = profile.ownSettings
            settings.ollamaModel = model
            _ = try await store.updateOwnSettings(profileID: id, to: settings)
        }
    }

    /// Saves the Rename files setting of a profile that has no link. CLERK-004-R38.
    public func setRenameFiles(_ id: UUID, _ rename: Bool) async {
        await perform {
            guard let profile = profiles.first(where: { $0.profileID == id }) else { throw SettingsStoreError.profileNotFound(id) }
            var settings = profile.ownSettings
            settings.renameFiles = rename
            _ = try await store.updateOwnSettings(profileID: id, to: settings)
        }
    }

    /// Lists the installed models at the Ollama address of a profile, and sets the status line. CLERK-013-R03, R04.
    public func refreshModels(for id: UUID) async {
        guard let settings = try? await store.effectiveSettings(profileID: id) else {
            installedModels = []
            ollamaStatus = nil
            return
        }
        await checkModels(address: settings.ollamaAddress, selected: settings.ollamaModel)
    }

    /// Lists the models at the default Ollama address, for a profile that is not created yet.
    public func refreshModelsForNewProfile() async {
        await checkModels(address: ProfileSettings.defaultOllamaAddress, selected: nil)
    }

    /// Lists the models at `text` and sets the status line.
    private func checkModels(address text: String, selected: String?) async {
        ollamaAddress = text
        guard let address = OllamaAddress.check(text) else {
            installedModels = []
            ollamaStatus = OllamaStatus.notLocal
            return
        }
        let models = await listModels(address)?.sorted()
        installedModels = models ?? []
        ollamaStatus = OllamaStatus.line(address: text, models: models, selected: selected)
    }

    /// Saves the Ollama address of a profile that has no link, then checks it. An address that is not on this Mac
    /// is not saved. CLERK-013-R01, R02.
    public func setOllamaAddress(_ id: UUID, to text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let address = OllamaAddress.check(trimmed) else {
            ollamaStatus = OllamaStatus.notLocal
            return
        }
        let saved = await perform {
            guard let profile = profiles.first(where: { $0.profileID == id }) else { throw SettingsStoreError.profileNotFound(id) }
            var settings = profile.ownSettings
            settings.ollamaAddress = address.absoluteString
            _ = try await store.updateOwnSettings(profileID: id, to: settings)
        }
        if saved {
            await refreshModels(for: id)
        }
    }

    /// The profiles that `id` may link to: the other profiles that have no link. CLERK-001-R12.
    public func linkChoices(for id: UUID) -> [Profile] {
        profiles.filter { $0.profileID != id && $0.linkedProfileID == nil }
    }

    /// The text that the app shows for `error`.
    public static func message(for error: SettingsStoreError) -> String {
        switch error {
        case .missingFields(let fields):
            let fieldNames = fields.map { field in
                switch field {
                case .name:
                    return "a name"
                case .ingestFolder:
                    return "an ingest folder"
                case .archiveRoot:
                    return "an archive root"
                }
            }
            return "Choose \(fieldNames.formatted())."
        case .invalidName(let nameError):
            return nameError.message
        case .profileNotFound:
            return "The profile no longer exists."
        case .writeFailed(let path):
            return "The settings cannot be saved in \(path)."
        case .readFailed(let path):
            return "The settings cannot be read from \(path)."
        case .folderBookmarkFailed:
            return "PDFiling Clerk cannot use that folder. Choose it again."
        case .linkRefused:
            return "That link is not allowed."
        case .folderLayoutBlocked(let blocks):
            return blocks.map(\.message).joined(separator: " ")
        }
    }
}
