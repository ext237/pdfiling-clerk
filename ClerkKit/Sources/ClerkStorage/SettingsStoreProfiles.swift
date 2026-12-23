import ClerkModel
import Foundation

extension SettingsStore {
    /// Enables or disables a profile. Enabling resolves its bookmarks again. CLERK-001-R01.
    public func setEnabled(id: UUID, to enabled: Bool, using bookmarks: FolderBookmarks) throws(SettingsStoreError) -> Profile {
        try loadIfNeeded()

        guard let index = profiles.firstIndex(where: { $0.profileID == id }) else {
            throw .profileNotFound(id)
        }

        var updated = profiles
        updated[index].enabled = enabled
        try write(updated)
        profiles = updated

        if enabled {
            return try refreshFolderAccess(id: id, using: bookmarks)
        } else {
            return updated[index]
        }
    }

    /// Removes a profile. Each profile linked to it keeps a copy of its settings, with the link off.
    /// No file in its folders changes. CLERK-001-R16, R21.
    public func removeProfile(id: UUID) throws(SettingsStoreError) {
        try loadIfNeeded()

        guard let index = profiles.firstIndex(where: { $0.profileID == id }) else {
            throw .profileNotFound(id)
        }

        var updated = profiles
        let removed = updated.remove(at: index)

        // Update linked profiles to copy the settings from the removed profile
        for linkedIndex in updated.indices where updated[linkedIndex].linkedProfileID == id {
            updated[linkedIndex].ownSettings = removed.ownSettings
            updated[linkedIndex].linkedProfileID = nil
        }

        try write(updated)
        profiles = updated
    }
}
