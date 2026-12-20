import ClerkModel
import Darwin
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
    public init(
        name: String,
        ingestFolder: FolderRef?,
        archiveRoot: FolderRef?,
        linkedProfileID: UUID?
    ) {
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
}

/// Reads and writes the profiles in `settings.json`, in the container folder.
public actor SettingsStore {
    /// The name of the settings file in the container folder.
    public static let fileName = "settings.json"

    /// The last saved profiles, in the order of the file.
    public internal(set) var profiles: [Profile] = []

    private let containerURL: URL
    private let fileURL: URL
    private var hasLoaded = false
    private var readFailure: SettingsStoreError?

    /// Makes a store for the settings file in `containerURL`.
    public init(containerURL: URL) {
        self.containerURL = containerURL
        fileURL = containerURL.appendingPathComponent(Self.fileName)
    }

    /// Reads the file into `profiles`. A missing file gives `[]`.
    public func load() throws(SettingsStoreError) {
        do {
            profiles = try SettingsFile.readProfiles(at: fileURL)
            hasLoaded = true
            readFailure = nil
        } catch {
            readFailure = error
            throw error
        }
    }

    /// Saves a new profile with the defaults and the starter categories.
    public func addProfile(_ draft: ProfileDraft) throws(SettingsStoreError) -> Profile {
        try loadIfNeeded()

        // Step 1: list each missing value, in a fixed order.
        var missing: [ProfileField] = []
        if draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            missing.append(.name)
        }
        if draft.ingestFolder == nil {
            missing.append(.ingestFolder)
        }
        if draft.archiveRoot == nil {
            missing.append(.archiveRoot)
        }
        guard missing.isEmpty, let ingest = draft.ingestFolder, let archive = draft.archiveRoot else {
            throw .missingFields(missing)
        }

        // Step 2: check the name against the other profiles.
        let name = try validatedName(draft.name, existingNames: profiles.map(\.name))

        // Step 2b: refuse a link that breaks a rule of CLERK-001-R15 or R24. Nothing is written.
        if let sourceID = draft.linkedProfileID {
            do throws(LinkError) {
                try ProfileLinks.checkLink(profileID: UUID(), to: sourceID, in: profiles)
            } catch {
                throw .linkRefused(error)
            }
        }

        // Step 3: make the profile. A linked profile also gets the defaults.
        let profileID = UUID()
        let profile = Profile(
            profileID: profileID,
            name: name,
            ingestFolder: ingest.bookmark,
            ingestFolderPath: ingest.path,
            ingestAccess: ingest.access,
            archiveRoot: archive.bookmark,
            archiveRootPath: archive.path,
            archiveAccess: archive.access,
            enabled: true,
            linkedProfileID: draft.linkedProfileID,
            ownSettings: .defaults(profileID: profileID)
        )

        // Step 4: change `profiles` only after the write succeeds.
        try write(profiles + [profile])
        profiles.append(profile)
        return profile
    }

    /// Changes the name of a profile.
    public func renameProfile(id: UUID, to name: String) throws(SettingsStoreError) -> Profile {
        try loadIfNeeded()

        guard let index = profiles.firstIndex(where: { $0.profileID == id }) else {
            throw .profileNotFound(id)
        }
        let others = profiles.enumerated().filter { $0.offset != index }.map(\.element.name)
        let validName = try validatedName(name, existingNames: others)

        var updated = profiles
        updated[index].name = validName
        try write(updated)
        profiles = updated
        return updated[index]
    }

    // Stub of CLERK-001-T03. The developer replaces the bodies of the next 3 methods.

    /// Resolves both bookmarks of one profile, and saves each change.
    public func refreshFolderAccess(id: UUID, using bookmarks: FolderBookmarks) throws(SettingsStoreError) -> Profile {
        throw .profileNotFound(id)
    }

    /// Resolves the bookmarks of each enabled profile, with one write.
    public func refreshEnabledProfiles(using bookmarks: FolderBookmarks) throws(SettingsStoreError) -> [Profile] {
        throw .readFailed(path: fileURL.path)
    }

    /// Saves a folder that the user selected for one folder of a profile.
    public func chooseFolder(
        id: UUID,
        folder: ProfileFolder,
        url: URL,
        using bookmarks: FolderBookmarks
    ) throws(SettingsStoreError) -> Profile {
        throw .profileNotFound(id)
    }

    // MARK: - Private

    /// Loads the file one time, before the first write.
    /// After a failed `load()`, it throws the same error until a `load()` succeeds.
    func loadIfNeeded() throws(SettingsStoreError) {
        if let readFailure {
            throw readFailure
        }
        if !hasLoaded {
            try load()
        }
    }

    private func validatedName(
        _ raw: String,
        existingNames: [String]
    ) throws(SettingsStoreError) -> String {
        do throws(ProfileNameError) {
            return try ProfileName.validate(raw, existingNames: existingNames)
        } catch {
            throw .invalidName(error)
        }
    }

    /// Writes the file in one step. A temporary file is renamed over `settings.json`.
    /// When a step fails, the old file stays.
    func write(_ newProfiles: [Profile]) throws(SettingsStoreError) {
        let path = fileURL.path

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let file = SettingsFile(schemaVersion: SettingsFile.currentSchemaVersion, profiles: newProfiles)
        guard let data = try? encoder.encode(file) else {
            throw .writeFailed(path: path)
        }

        let temporaryName = ".\(Self.fileName).\(UUID().uuidString).tmp"
        let temporaryPath = containerURL.appendingPathComponent(temporaryName).path
        let created = FileManager.default.createFile(
            atPath: temporaryPath,
            contents: data,
            attributes: [.posixPermissions: 0o600]
        )
        guard created else {
            // The cleanup error is ignored on purpose. The real error is thrown next.
            try? FileManager.default.removeItem(atPath: temporaryPath)
            throw .writeFailed(path: path)
        }

        guard Darwin.rename(temporaryPath, path) == 0 else {
            // The cleanup error is ignored on purpose. The real error is thrown next.
            try? FileManager.default.removeItem(atPath: temporaryPath)
            throw .writeFailed(path: path)
        }
    }
}
