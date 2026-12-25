import ClerkEngine
import ClerkModel
import ClerkStorage
import Foundation

/// Keeps the folder names in the settings equal to the folders of the archive roots, so Settings and the next run see them.
/// CLERK-007-R11, R19, R30, R31.
public enum CategorySync {

    /// Makes each profile's list match the top-level folders of its archive root, and saves it when it changed.
    /// An archive root with no folder gets the starter folders. A linked profile uses
    /// the list of its source, so only profiles with no link are looked at. An archive root that is not there
    /// (an unplugged disk) changes nothing.
    public static func saveFoundFolders(containerURL: URL) async {
        let store = SettingsStore(containerURL: containerURL)
        guard (try? await store.load()) != nil else {
            return
        }
        let session = FolderAccessSession()
        defer { session.close() }
        for profile in await store.profiles where profile.linkedProfileID == nil {
            let ingest = session.open(profile.ingestFolder)
            guard let archive = session.open(profile.archiveRoot), isFolder(archive),
                  FolderMirror.readableFolderNames(in: archive, excluding: ingest) != nil else {
                continue
            }
            var settings = profile.ownSettings
            // An archive root with no folder gets folders. The first look makes the list of the settings,
            // with any names changed before the archive root was chosen; later, the starter folders,
            // not the folders that were just deleted.
            let made = settings.foldersMade == true ? [] : settings.categories
            _ = try? FolderMirror.makeStarterFolders(for: made, in: archive)
            settings.foldersMade = true
            guard let names = FolderMirror.readableFolderNames(in: archive, excluding: ingest) else {
                continue
            }
            settings.categories = FolderMirror.merge(folderNames: names, stored: settings.categories, profileID: profile.profileID)
            guard settings != profile.ownSettings else {
                continue
            }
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

    private static func isFolder(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) && isDirectory.boolValue
    }
}
