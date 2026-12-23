import ClerkEngine
import ClerkModel
import ClerkStorage
import Foundation

/// Saves the category folders of the archive roots in the settings, so Settings and the next run see them.
/// CLERK-007-R11, R19, R20.
public enum CategorySync {

    /// Adds each new top-level folder of each archive root as a checked category, and saves it.
    /// A linked profile uses the categories of its source, so only profiles with no link are scanned.
    public static func saveFoundFolders(containerURL: URL) async {
        let store = SettingsStore(containerURL: containerURL)
        guard (try? await store.load()) != nil else {
            return
        }
        let session = FolderAccessSession()
        defer { session.close() }
        for profile in await store.profiles where profile.linkedProfileID == nil {
            guard let archive = session.open(profile.archiveRoot) else {
                continue
            }
            let found = CategoryScan.scan(
                archiveRoot: archive, categories: profile.ownSettings.categories, profileID: profile.profileID)
            guard found.categories != profile.ownSettings.categories else {
                continue
            }
            var settings = profile.ownSettings
            settings.categories = found.categories
            _ = try? await store.updateOwnSettings(profileID: profile.profileID, to: settings)
        }
    }

    /// Saves a category that the model made during a run, checked, in the profile that owns the categories.
    public static func saveNewCategory(_ name: String, profileName: String, containerURL: URL) async {
        let store = SettingsStore(containerURL: containerURL)
        guard (try? await store.load()) != nil else {
            return
        }
        let profiles = await store.profiles
        guard let profile = profiles.first(where: { $0.name == profileName }) else {
            return
        }
        let owner = profiles.first(where: { $0.profileID == profile.linkedProfileID }) ?? profile
        var settings = owner.ownSettings
        let key = CategoryName.comparisonKey(name)
        guard !settings.categories.contains(where: { CategoryName.comparisonKey($0.name) == key }) else {
            return
        }
        settings.categories.append(FilingCategory(
            id: UUID(), profileID: owner.profileID, name: name, checked: true, removed: false, source: .model))
        _ = try? await store.updateOwnSettings(profileID: owner.profileID, to: settings)
    }
}
