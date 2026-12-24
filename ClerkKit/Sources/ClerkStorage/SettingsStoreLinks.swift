import ClerkModel
import Foundation

// The link methods of the store (CLERK-001-T06).
// Each write changes `profiles` only after the write succeeds.
extension SettingsStore {
    /// Sets or removes the link of a profile.
    public func setLink(profileID: UUID, to sourceID: UUID?) throws(SettingsStoreError) -> Profile {
        try loadIfNeeded()
        let index = try indexOfProfile(profileID)

        if let sourceID {
            do throws(LinkError) {
                try ProfileLinks.checkLink(profileID: profileID, to: sourceID, in: profiles)
            } catch {
                throw .linkRefused(error)
            }
        }

        var updated = profiles
        updated[index].linkedProfileID = sourceID
        try write(updated)
        profiles = updated
        return updated[index]
    }

    /// Replaces the settings that a profile owns.
    public func updateOwnSettings(
        profileID: UUID,
        to settings: ProfileSettings
    ) throws(SettingsStoreError) -> Profile {
        try loadIfNeeded()
        let index = try indexOfProfile(profileID)

        var updated = profiles
        updated[index].ownSettings = settings
        try write(updated)
        profiles = updated
        return updated[index]
    }

    /// Gives the settings that a profile uses. The value is computed on each call,
    /// so a change to the source shows at once (CLERK-001-R14).
    public func effectiveSettings(profileID: UUID) throws(SettingsStoreError) -> ProfileSettings {
        try loadIfNeeded()
        let index = try indexOfProfile(profileID)
        return ProfileLinks.effectiveSettings(of: profiles[index], in: profiles)
    }

    /// Turns off each stored link that is not valid, and saves the result.
    public func repairLinks() throws(SettingsStoreError) -> [TurnedOffLink] {
        try loadIfNeeded()
        let result = ProfileLinks.repair(profiles)
        if result.turnedOff.isEmpty {
            return []
        }
        try write(result.profiles)
        profiles = result.profiles
        return result.turnedOff
    }

    /// Find the position of a profile, or throw when no profile has the ID.
    private func indexOfProfile(_ profileID: UUID) throws(SettingsStoreError) -> Int {
        guard let index = profiles.firstIndex(where: { $0.profileID == profileID }) else {
            throw .profileNotFound(profileID)
        }
        return index
    }
}
