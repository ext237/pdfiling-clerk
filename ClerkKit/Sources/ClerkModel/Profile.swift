import Foundation

/// Whether the app can use a folder of a profile.
public enum FolderAccess: String, Codable, Equatable, Sendable {
    /// The app can open the folder.
    case ready = "ready"
    /// The folder is lost, in the Trash, or not mounted. The user must choose it again.
    case needsFolderAccess = "needs_folder_access"
}

/// A folder with its saved access. It is the input of a new profile.
/// `Profile` does not store it.
public struct FolderRef: Codable, Equatable, Sendable {
    /// The security-scoped bookmark data of the folder.
    public var bookmark: Data
    /// The path of the folder, for display.
    public var path: String
    /// Whether the app can open the folder.
    public var access: FolderAccess

    /// Makes a folder reference.
    public init(bookmark: Data, path: String, access: FolderAccess) {
        self.bookmark = bookmark
        self.path = path
        self.access = access
    }
}

/// One filing profile. The properties are the fields of the CLERK-001 **Data** section.
/// `ingestFolder` and `archiveRoot` hold the bookmark data of the folders.
public struct Profile: Codable, Equatable, Sendable {
    /// The unique ID of the profile.
    public var profileID: UUID
    /// The saved name. It has 1 to 40 characters and is unique, ignoring case.
    public var name: String
    /// The bookmark data of the ingest folder.
    public var ingestFolder: Data
    /// The path of the ingest folder, for display.
    public var ingestFolderPath: String
    /// Whether the app can open the ingest folder.
    public var ingestAccess: FolderAccess
    /// The bookmark data of the archive root.
    public var archiveRoot: Data
    /// The path of the archive root, for display.
    public var archiveRootPath: String
    /// Whether the app can open the archive root.
    public var archiveAccess: FolderAccess
    /// Whether the profile is on.
    public var enabled: Bool
    /// The ID of the profile whose settings this profile uses, or `nil` when there is no link.
    public var linkedProfileID: UUID?
    /// The settings that the profile owns. The app ignores them while a link is on.
    public var ownSettings: ProfileSettings

    /// Makes a profile from each stored property.
    public init(
        profileID: UUID,
        name: String,
        ingestFolder: Data,
        ingestFolderPath: String,
        ingestAccess: FolderAccess,
        archiveRoot: Data,
        archiveRootPath: String,
        archiveAccess: FolderAccess,
        enabled: Bool,
        linkedProfileID: UUID?,
        ownSettings: ProfileSettings
    ) {
        self.profileID = profileID
        self.name = name
        self.ingestFolder = ingestFolder
        self.ingestFolderPath = ingestFolderPath
        self.ingestAccess = ingestAccess
        self.archiveRoot = archiveRoot
        self.archiveRootPath = archiveRootPath
        self.archiveAccess = archiveAccess
        self.enabled = enabled
        self.linkedProfileID = linkedProfileID
        self.ownSettings = ownSettings
    }

    // The JSON keys are explicit. A key strategy would turn `profile_id` into `profileId`.
    private enum CodingKeys: String, CodingKey {
        case profileID = "profile_id"
        case name
        case ingestFolder = "ingest_folder"
        case ingestFolderPath = "ingest_folder_path"
        case ingestAccess = "ingest_access"
        case archiveRoot = "archive_root"
        case archiveRootPath = "archive_root_path"
        case archiveAccess = "archive_access"
        case enabled
        case linkedProfileID = "linked_profile_id"
        case ownSettings = "own_settings"
    }
}
