import ClerkModel
import Foundation

/// The categories after a scan of the archive root, and the folders the scan did not add.
public struct CategoryScanResult: Equatable, Sendable {
    /// The categories of the profile, unchanged and in their order, then one new category for each found folder.
    public var categories: [FilingCategory]
    /// The names of the top-level folders that break CLERK-007-R12 or R14, sorted. The app does not index them.
    public var skippedFolders: [String]

    public init(categories: [FilingCategory], skippedFolders: [String]) {
        self.categories = categories
        self.skippedFolders = skippedFolders
    }
}

/// Finds new top-level folders of an archive root. CLERK-007-R19, R20, R26.
public enum CategoryScan {

    /// Adds each new top-level folder of `archiveRoot` to `categories` as a checked category.
    /// - Parameters:
    ///   - archiveRoot: the archive root of the profile.
    ///   - categories: the categories of the profile, in any state.
    ///   - profileID: the profile of the new categories.
    ///   - makeID: makes the ID of each new category.
    ///   - ingestFolder: the ingest folder of the profile. When it is inside the archive root, it is not a
    ///     category, and a category with its name is removed. CLERK-007-R39.
    public static func scan(
        archiveRoot: URL,
        categories: [FilingCategory],
        profileID: UUID,
        makeID: () -> UUID = UUID.init,
        excluding ingestFolder: URL? = nil
    ) -> CategoryScanResult {
        let entries = (try? FileManager.default.contentsOfDirectory(at: archiveRoot, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey], options: [.skipsHiddenFiles])) ?? []

        let directoryEntries = entries.filter { entry in
            let resourceValues = try? entry.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
            return resourceValues?.isDirectory == true && resourceValues?.isSymbolicLink != true
                && !(ingestFolder.map { FolderMirror.isSameFolder(entry, $0) } ?? false)
        }

        let sortedNames = directoryEntries.map { $0.lastPathComponent }.sorted()

        var result = categories
        if let ingestFolder, FolderMirror.isSameFolder(ingestFolder.deletingLastPathComponent(), archiveRoot) {
            let name = ingestFolder.lastPathComponent.lowercased()
            result.removeAll { $0.name.lowercased() == name }
        }
        var skipped: [String] = []

        for name in sortedNames {
            let problem = CategoryName.problem(name)

            if let problem = problem, problem != .privateData {
                skipped.append(name)
                continue
            }

            let existingCategory = result.first { $0.name.lowercased() == name.lowercased() }
            if existingCategory != nil {
                continue
            }

            let newCategory = FilingCategory(
                id: makeID(),
                profileID: profileID,
                name: name,
                checked: true,
                removed: false,
                source: .found)
            result.append(newCategory)
        }

        return CategoryScanResult(categories: result, skippedFolders: skipped.sorted())
    }
}
