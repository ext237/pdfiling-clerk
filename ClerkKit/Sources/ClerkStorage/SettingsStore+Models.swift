import ClerkModel
import Foundation

/// The input of a new profile.
public struct ProfileDraft: Sendable {
    /// The name that the user typed. The store trims and checks it.
    public var name: String
    /// The ingest folder, or `nil` when the user has not chosen one.
    public var ingestFolder: FolderRef?
    /// The archive root, or `nil` when the user has not chosen one.
    public var archiveRoot: FolderRef?
    /// The ID of the profile to link to, or `nil` for no link.
    public var linkedProfileID: UUID?

    /// Makes a draft.
    public init(name: String, ingestFolder: FolderRef?, archiveRoot: FolderRef?, linkedProfileID: UUID?) {
        self.name = name
        self.ingestFolder = ingestFolder
        self.archiveRoot = archiveRoot
        self.linkedProfileID = linkedProfileID
    }
}

/// A value that a new profile must have.
public enum ProfileField: String, Sendable {
    /// The profile name.
    case name = "name"
    /// The ingest folder.
    case ingestFolder = "ingest_folder"
    /// The archive root.
    case archiveRoot = "archive_root"
}

/// The reasons that the settings store refuses or fails.
public enum SettingsStoreError: Error, Equatable, Sendable {
    /// A new profile has no value for each listed field.
    case missingFields([ProfileField])
    /// The name breaks a rule of CLERK-001-R03.
    case invalidName(ProfileNameError)
    /// No profile has this ID.
    case profileNotFound(UUID)
    /// The store could not write `settings.json`. The last saved profiles stay.
    case writeFailed(path: String)
    /// The store could not read `settings.json`. The file stays as it is.
    case readFailed(path: String)
    /// A selected folder could not be saved. Nothing was written.
    case folderBookmarkFailed(FolderBookmarkError)
    /// The link breaks a rule of CLERK-001-R15 or CLERK-001-R24.
    case linkRefused(LinkError)
    /// The folders break the folder rule between profiles (CLERK-001-R36). Nothing was written.
    case folderLayoutBlocked([FolderLayoutBlock])
}
