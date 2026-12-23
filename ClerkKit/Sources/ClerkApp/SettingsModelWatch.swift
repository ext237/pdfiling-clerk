import ClerkModel
import ClerkStorage
import Foundation

extension SettingsModel {
    /// CLERK-011-R03, R05, R06: saves the watch setting of a profile, enables the profile when the setting
    /// is turned on, then installs or removes the background job.
    public func setWatchInBackground(_ id: UUID, _ watch: Bool) async {
        await perform {
            guard let profile = profiles.first(where: { $0.profileID == id }) else {
                throw SettingsStoreError.profileNotFound(id)
            }
            if watch, !profile.enabled {
                _ = try await store.setEnabled(id: id, to: true, using: bookmarks)
            }
            var settings = profile.ownSettings
            settings.watchInBackground = watch
            _ = try await store.updateOwnSettings(profileID: id, to: settings)
        }
        syncBackgroundJob()
    }

    /// Installs the job while an enabled profile watches its folder, and removes it when none does.
    public func syncBackgroundJob() {
        let anyWatched = profiles.contains { $0.enabled && $0.ownSettings.watchInBackground }
        jobState = jobControl.sync(anyWatched)
    }

    /// CLERK-011-R02: the text next to the watch checkbox.
    public static let watchText = "Checks this folder about once a minute while you're logged in. "
        + "Files are processed using this profile's settings. If the app is open and processing is Off, the check skips filing."
}
