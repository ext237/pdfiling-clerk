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
    /// The folders break the folder rule between profiles (CLERK-001-R36). Nothing was written.
    case folderLayoutBlocked([FolderLayoutBlock])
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

        // Step 3b: refuse layouts that overlap another profile's protected folders.
        let layoutBlocks = FolderLayout.check(profile, against: profiles)
        guard layoutBlocks.isEmpty else {
            throw .folderLayoutBlocked(layoutBlocks)
        }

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

    /// Resolves both bookmarks of one profile, and saves each change.
    /// It works on a disabled profile too. The path of a `ready` folder always comes from its bookmark.
    public func refreshFolderAccess(id: UUID, using bookmarks: FolderBookmarks) throws(SettingsStoreError) -> Profile {
        try loadIfNeeded()

        guard let index = profiles.firstIndex(where: { $0.profileID == id }) else {
            throw .profileNotFound(id)
        }
        var updated = profiles
        updated[index] = Self.refreshedFolders(of: profiles[index], using: bookmarks)
        try saveIfChanged(updated)
        return updated[index]
    }

    /// Resolves the bookmarks of each enabled profile, with one write.
    /// Returns all profiles, in the order of the file.
    public func refreshEnabledProfiles(using bookmarks: FolderBookmarks) throws(SettingsStoreError) -> [Profile] {
        try loadIfNeeded()

        let updated = profiles.map { profile in
            profile.enabled ? Self.refreshedFolders(of: profile, using: bookmarks) : profile
        }
        try saveIfChanged(updated)
        return updated
    }

    /// Saves a folder that the user selected for one folder of a profile.
    /// When the system cannot make a usable bookmark, nothing is written (CLERK-001-R30).
    public func chooseFolder(
        id: UUID,
        folder: ProfileFolder,
        url: URL,
        using bookmarks: FolderBookmarks
    ) throws(SettingsStoreError) -> Profile {
        try loadIfNeeded()

        guard let index = profiles.firstIndex(where: { $0.profileID == id }) else {
            throw .profileNotFound(id)
        }
        let selected: FolderRef
        do throws(FolderBookmarkError) {
            selected = try bookmarks.folderRef(for: url)
        } catch {
            throw .folderBookmarkFailed(error)
        }

        var updated = profiles
        updated[index].setFolderRef(selected, for: folder)
        let layoutBlocks = FolderLayout.check(updated[index], against: profiles)
        guard layoutBlocks.isEmpty else {
            throw .folderLayoutBlocked(layoutBlocks)
        }
        try saveIfChanged(updated)
        return updated[index]
    }

    // MARK: - Folder refresh

    /// Applies the folder rule to both folders of `profile`.
    static func refreshedFolders(of profile: Profile, using bookmarks: FolderBookmarks) -> Profile {
        var refreshed = profile
        for folder in [ProfileFolder.ingestFolder, .archiveRoot] {
            let stored = profile.folderRef(for: folder)
            refreshed.setFolderRef(refreshedFolder(stored, using: bookmarks), for: folder)
        }
        return refreshed
    }

    /// The folder rule for one stored folder.
    /// - A folder that fails a check keeps its bookmark and path, and gets `needs_folder_access`.
    /// - A `ready` folder gets the path of its bookmark. The stored path is never used to find the folder.
    /// - A stale bookmark is replaced. When the new bookmark fails, the old one stays, and the next refresh
    ///   tries again.
    static func refreshedFolder(_ stored: FolderRef, using bookmarks: FolderBookmarks) -> FolderRef {
        let resolution = bookmarks.resolve(stored.bookmark)
        guard resolution.access == .ready, let resolvedURL = resolution.url else {
            return FolderRef(bookmark: stored.bookmark, path: stored.path, access: .needsFolderAccess)
        }

        let current = FolderRef(bookmark: stored.bookmark, path: resolvedURL.path, access: .ready)
        guard resolution.isStale else {
            return current
        }
        do throws(FolderBookmarkError) {
            return try bookmarks.folderRef(for: resolvedURL)
        } catch {
            // The error is not passed up on purpose (CLERK-001-R08). The old bookmark still resolves.
            return current
        }
    }

    /// Writes `updated` when it differs from `profiles`. `profiles` changes only after the write succeeds.
    private func saveIfChanged(_ updated: [Profile]) throws(SettingsStoreError) {
        guard updated != profiles else {
            return
        }
        try write(updated)
        profiles = updated
    }

    // MARK: - Private

    /// Reads the file again before each change, so a change saved by another store or process
    /// (the Settings window, the run, or `clerk`) is not overwritten.
    /// After a failed `load()`, it throws the same error until a `load()` succeeds.
    func loadIfNeeded() throws(SettingsStoreError) {
        if let readFailure {
            throw readFailure
        }
        try load()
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

// Reads and sets one folder of a profile as a `FolderRef`, so that the folder rule handles both folders.
extension Profile {
    fileprivate func folderRef(for folder: ProfileFolder) -> FolderRef {
        switch folder {
        case .ingestFolder:
            return FolderRef(bookmark: ingestFolder, path: ingestFolderPath, access: ingestAccess)
        case .archiveRoot:
            return FolderRef(bookmark: archiveRoot, path: archiveRootPath, access: archiveAccess)
        }
    }

    fileprivate mutating func setFolderRef(_ ref: FolderRef, for folder: ProfileFolder) {
        switch folder {
        case .ingestFolder:
            ingestFolder = ref.bookmark
            ingestFolderPath = ref.path
            ingestAccess = ref.access
        case .archiveRoot:
            archiveRoot = ref.bookmark
            archiveRootPath = ref.path
            archiveAccess = ref.access
        }
    }
}
