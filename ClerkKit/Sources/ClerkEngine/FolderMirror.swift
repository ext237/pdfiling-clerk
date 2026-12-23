import ClerkModel
import Foundation

/// The category list as a mirror of the top-level folders of the archive root. CLERK-007-R30, R31.
public enum FolderMirror {

    /// The names of the top-level folders of `archiveRoot` that a category may use, sorted with `sorted()`.
    /// Skips hidden entries, files, symbolic links, and names that break CLERK-007-R12 or R14.
    public static func folderNames(in archiveRoot: URL) -> [String] {
        []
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
        stored
    }

    /// When `archiveRoot` has no folder in `folderNames(in:)`, makes a folder for each category of `stored`
    /// that is not removed and whose name may be a folder. Returns the names of the folders made, in the order of `stored`.
    public static func makeStarterFolders(for stored: [FilingCategory], in archiveRoot: URL) throws -> [String] {
        []
    }
}
