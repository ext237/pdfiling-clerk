import ClerkClassify
import ClerkModel
import ClerkStorage
import Foundation
import Observation

/// The state of the Settings window: the profiles and their actions. CLERK-001-R01, R12, R19.
@MainActor
@Observable
public final class SettingsModel {
    /// The saved profiles, in the order of the file.
    public private(set) var profiles: [Profile] = []
    /// The models installed in Ollama for the selected profile, sorted.
    public private(set) var installedModels: [String] = []
    /// The message of the last action that failed, or nil.
    public var errorMessage: String?

    private let store: SettingsStore
    private let bookmarks = FolderBookmarks()
    private let listModels: @Sendable (URL) async -> [String]

    /// Makes the model for the settings in `containerURL`. `listModels` lists the models at an Ollama address.
    public init(
        containerURL: URL,
        listModels: @escaping @Sendable (URL) async -> [String] = { address in
            (try? await OllamaClient(address: address).installedModels()) ?? []
        }
    ) {
        store = SettingsStore(containerURL: containerURL)
        self.listModels = listModels
    }

    /// Reads the saved profiles.
    public func load() async {
    }

    /// Adds a profile with two folders from the folder picker. Returns true when it was saved.
    public func addProfile(name: String, ingest: URL, archive: URL) async -> Bool {
        false
    }

    /// Renames a profile.
    public func rename(_ id: UUID, to name: String) async {
    }

    /// Enables or disables a profile.
    public func setEnabled(_ id: UUID, _ enabled: Bool) async {
    }

    /// Removes a profile. The caller asked for confirmation first. CLERK-001-R16.
    public func remove(_ id: UUID) async {
    }

    /// Links a profile to `source`, or turns the link off when `source` is nil. CLERK-001-R12.
    public func setLink(_ id: UUID, to source: UUID?) async {
    }

    /// Saves a folder from the folder picker for one folder of a profile. CLERK-001-R19.
    public func chooseFolder(_ id: UUID, _ folder: ProfileFolder, url: URL) async {
    }

    /// Saves the Ollama model of a profile that has no link.
    public func setModel(_ id: UUID, to model: String?) async {
    }

    /// Lists the installed models at the Ollama address of a profile.
    public func refreshModels(for id: UUID) async {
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
            return "Choose " + fieldNames.joined(separator: ", ") + "."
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
