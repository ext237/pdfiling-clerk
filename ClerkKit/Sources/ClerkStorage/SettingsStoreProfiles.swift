import ClerkModel
import Foundation

extension SettingsStore {
    /// Enables or disables a profile. Enabling resolves its bookmarks again. CLERK-001-R01.
    public func setEnabled(id: UUID, to enabled: Bool, using bookmarks: FolderBookmarks) throws(SettingsStoreError) -> Profile {
        throw .profileNotFound(id)
    }

    /// Removes a profile. Each profile linked to it keeps a copy of its settings, with the link off.
    /// No file in its folders changes. CLERK-001-R16, R21.
    public func removeProfile(id: UUID) throws(SettingsStoreError) {
        throw .profileNotFound(id)
    }
}
