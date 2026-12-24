import ClerkModel
import Foundation

extension SettingsStore {
    /// Applies the folder rule to both folders of `profile`.
    static func refreshedFolders(of profile: Profile, using bookmarks: FolderBookmarks) -> Profile {
        var refreshed = profile
        for folder in [ProfileFolder.ingestFolder, .archiveRoot] {
            let stored = profile.folderRef(for: folder)
            refreshed.setFolderRef(refreshedFolder(stored, using: bookmarks), for: folder)
        }
        return refreshed
    }

    /// Resolves one stored folder and refreshes stale bookmarks.
    /// - A failed check preserves the bookmark and path and marks the folder inaccessible.
    /// - A ready folder always gets its path from the resolved bookmark.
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

    /// Writes `updated` when it differs from the current profiles.
    func saveIfChanged(_ updated: [Profile]) throws(SettingsStoreError) {
        guard updated != profiles else {
            return
        }
        try write(updated)
        profiles = updated
    }
}

/// Provides folder references for profile folder fields.
extension Profile {
    /// Returns the stored reference for one profile folder.
    func folderRef(for folder: ProfileFolder) -> FolderRef {
        switch folder {
        case .ingestFolder:
            return FolderRef(bookmark: ingestFolder, path: ingestFolderPath, access: ingestAccess)
        case .archiveRoot:
            return FolderRef(bookmark: archiveRoot, path: archiveRootPath, access: archiveAccess)
        }
    }

    /// Replaces one profile folder reference.
    mutating func setFolderRef(_ ref: FolderRef, for folder: ProfileFolder) {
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
