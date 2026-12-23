import ClerkModel
import Foundation

/// The category list as a mirror of the top-level folders of the archive root. CLERK-007-R30, R31.
public enum FolderMirror {

    /// The names of the top-level folders of `archiveRoot` that a category may use, sorted with `sorted()`.
    /// Skips hidden entries, files, symbolic links, and names that break CLERK-007-R12 or R14.
    public static func folderNames(in archiveRoot: URL) -> [String] {
        readableFolderNames(in: archiveRoot) ?? []
    }

    /// The names of `folderNames(in:)`, or nil when the archive root cannot be read. A list must not be
    /// emptied because of a read error: the unchecked state of each folder would be lost. CLERK-007-R20.
    public static func readableFolderNames(in archiveRoot: URL) -> [String]? {
        guard let entries = try? FileManager.default.contentsOfDirectory(
            at: archiveRoot, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey], options: [.skipsHiddenFiles]) else {
            return nil
        }

        return entries
            .compactMap { entry in
                let resourceValues = try? entry.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
                let isDirectory = resourceValues?.isDirectory ?? false
                let isSymbolicLink = resourceValues?.isSymbolicLink ?? false
                
                guard isDirectory && !isSymbolicLink else {
                    return nil
                }
                
                return entry.lastPathComponent
            }
            .filter { name in
                let problem = CategoryName.problem(name)
                return problem == nil || problem == .privateData
            }
            .sorted()
    }

    /// The list after a look at the folders: one category for each name of `folderNames`, in that order.
    /// A name that matches a category of `stored`, ignoring case, keeps that category's ID, checkmark and source.
    /// A new name is a checked category with source `found`. A category with no folder leaves the list.
    public static func merge(
        folderNames: [String],
        stored: [FilingCategory],
        profileID: UUID,
        makeID: () -> UUID = UUID.init
    ) -> [FilingCategory] {
        var result: [FilingCategory] = []
        
        for name in folderNames {
            // Find existing category with matching name (case insensitive)
            let existingCategory = stored.first { category in
                category.name.lowercased() == name.lowercased()
            }
            
            if let category = existingCategory {
                // Keep the existing category's ID, checkmark and source
                result.append(FilingCategory(
                    id: category.id,
                    profileID: profileID,
                    name: name,
                    checked: category.checked,
                    removed: false,
                    source: category.source
                ))
            } else {
                // Create a new checked category with source .found
                result.append(FilingCategory(
                    id: makeID(),
                    profileID: profileID,
                    name: name,
                    checked: true,
                    removed: false,
                    source: .found
                ))
            }
        }
        
        return result
    }

    /// When `archiveRoot` has no folder in `folderNames(in:)`, makes a folder for each category of `stored`
    /// that is not removed and whose name may be a folder. Returns the names of the folders made, in the order of `stored`.
    public static func makeStarterFolders(for stored: [FilingCategory], in archiveRoot: URL) throws -> [String] {
        let existingFolderNames = folderNames(in: archiveRoot)
        
        // If there are already folders, return empty array
        guard existingFolderNames.isEmpty else {
            return []
        }
        
        var createdFolders: [String] = []
        
        for category in stored {
            // Skip removed categories or categories with invalid names (except privateData)
            let problem = CategoryName.problem(category.name)
            if category.removed || (problem != nil && problem != .privateData) {
                continue
            }
            
            // Create the directory
            let folderURL = archiveRoot.appendingPathComponent(category.name, isDirectory: true)
            try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: false)
            
            // Add to result
            createdFolders.append(category.name)
        }
        
        return createdFolders
    }
}
