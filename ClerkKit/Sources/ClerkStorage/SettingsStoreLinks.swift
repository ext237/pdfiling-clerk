import ClerkModel
import Foundation

// Scaffold of CLERK-001-T06. The developer replaces each body.

extension SettingsStore {
    /// Sets or removes the link of a profile.
    public func setLink(profileID: UUID, to sourceID: UUID?) throws(SettingsStoreError) -> Profile {
        guard let profile = profiles.first(where: { $0.profileID == profileID }) else {
            throw .profileNotFound(profileID)
        }
        return profile
    }

    /// Replaces the settings that a profile owns.
    public func updateOwnSettings(
        profileID: UUID,
        to settings: ProfileSettings
    ) throws(SettingsStoreError) -> Profile {
        guard let profile = profiles.first(where: { $0.profileID == profileID }) else {
            throw .profileNotFound(profileID)
        }
        return profile
    }

    /// Gives the settings that a profile uses.
    public func effectiveSettings(profileID: UUID) throws(SettingsStoreError) -> ProfileSettings {
        guard let profile = profiles.first(where: { $0.profileID == profileID }) else {
            throw .profileNotFound(profileID)
        }
        return profile.ownSettings
    }

    /// Turns off each stored link that is not valid, and saves the result.
    public func repairLinks() throws(SettingsStoreError) -> [TurnedOffLink] {
        []
    }
}
