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
    public static func scan(
        archiveRoot: URL,
        categories: [FilingCategory],
        profileID: UUID,
        makeID: () -> UUID = UUID.init
    ) -> CategoryScanResult {
        let entries = (try? FileManager.default.contentsOfDirectory(at: archiveRoot, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey], options: [.skipsHiddenFiles])) ?? []

        // Filter for directories only (not symbolic links)
        let directoryEntries = entries.filter { entry in
            let resourceValues = try? entry.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
            return resourceValues?.isDirectory == true && resourceValues?.isSymbolicLink != true
        }

        // Get last component names and sort them
        let sortedNames = directoryEntries.map { $0.lastPathComponent }.sorted()

        var result = categories
        var skipped: [String] = []

        for name in sortedNames {
            let problem = CategoryName.problem(name)

            // Skip if there's a problem and it's not privateData
            if let problem = problem, problem != .privateData {
                skipped.append(name)
                continue
            }

            // Check if category with this name already exists (case insensitive)
            let existingCategory = result.first { $0.name.lowercased() == name.lowercased() }
            if existingCategory != nil {
                // Category already exists, keep its state
                continue
            }

            // Add new category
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
