import ClerkModel
import Foundation

/// Why a folder action changed nothing.
public enum FolderActionError: Error, Equatable, Sendable {
    /// The name breaks a name rule. CLERK-007-R15.
    case refused(CategoryNameProblem)
    /// Another folder name of the list matches the name. The value is its stored spelling.
    case nameInUse(String)
    /// A different folder with the new name exists. CLERK-007-R17.
    case folderExists(String)
    /// The folder holds files, so it is not removed. CLERK-007-R33.
    case hasFiles(String)
    /// A file step failed. The renames already made were undone. CLERK-007-R25.
    case fileStepFailed(String)
}

/// Add, rename, and remove a folder name and its folder. CLERK-007-R15, R16, R17, R25, R32, R33.
public enum FolderActions {

    /// Makes the folder `name` in `archiveRoot`, and returns `list` with a new checked category, source `user`.
    public static func add(
        _ name: String,
        to list: [FilingCategory],
        profileID: UUID,
        archiveRoot: URL,
        makeID: () -> UUID = UUID.init
    ) throws -> [FilingCategory] {
        list
    }

    /// Renames the folder of category `id` to `newName` in each of `archiveRoots` that has it, all or nothing,
    /// and returns `list` with the new name.
    public static func rename(_ id: UUID, to newName: String, in list: [FilingCategory], archiveRoots: [URL]) throws -> [FilingCategory] {
        list
    }

    /// Moves the folder of category `id` in `archiveRoot` to the Trash with `trash` when it holds no file,
    /// and returns `list` without the category.
    public static func remove(
        _ id: UUID,
        from list: [FilingCategory],
        archiveRoot: URL,
        trash: (URL) throws -> Void = { try FileManager.default.trashItem(at: $0, resultingItemURL: nil) }
    ) throws -> [FilingCategory] {
        list
    }
}
