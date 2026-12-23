import ClerkModel
import Foundation

extension SettingsStore {
    /// Replaces every profile in one step: a restore of a backup. When the write fails, the old settings stay.
    /// CLERK-012-R16, R17.
    public func replaceAll(with newProfiles: [Profile]) throws(SettingsStoreError) {
        try loadIfNeeded()
        try write(newProfiles)
        profiles = newProfiles
    }
}
