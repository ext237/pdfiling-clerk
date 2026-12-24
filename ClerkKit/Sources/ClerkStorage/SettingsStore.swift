import ClerkModel
import Darwin
import Foundation

/// Reads and writes the profiles in `settings.json`, in the container folder.
public actor SettingsStore {
    /// The name of the settings file in the container folder.
    public static let fileName = "settings.json"

    /// The last saved profiles, in the order of the file.
    public internal(set) var profiles: [Profile] = []

    /// The container folder used for settings storage.
    let containerURL: URL
    /// The settings file URL.
    let fileURL: URL
    /// Whether the store has loaded its file.
    var hasLoaded = false
    /// The error from the most recent failed load.
    var readFailure: SettingsStoreError?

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

        let name = try validatedName(draft.name, existingNames: profiles.map(\.name))

        // Refuse a link that breaks a rule of CLERK-001-R15 or R24. Nothing is written.
        if let sourceID = draft.linkedProfileID {
            do throws(LinkError) {
                try ProfileLinks.checkLink(profileID: UUID(), to: sourceID, in: profiles)
            } catch {
                throw .linkRefused(error)
            }
        }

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

        // Refuse layouts that overlap another profile's protected folders.
        let layoutBlocks = FolderLayout.check(profile, against: profiles)
        guard layoutBlocks.isEmpty else {
            throw .folderLayoutBlocked(layoutBlocks)
        }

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

}
