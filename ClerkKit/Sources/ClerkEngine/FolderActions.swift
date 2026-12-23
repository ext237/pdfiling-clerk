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
        let check = CategoryName.check(name, in: list)
        let clean: String
        switch check {
        case .existing(let other):
            throw FolderActionError.nameInUse(other.name)
        case .notAllowed(let other):
            throw FolderActionError.nameInUse(other.name)
        case .new(let trimmed):
            clean = trimmed
        case .refused(let problem):
            throw FolderActionError.refused(problem)
        }
        
        do {
            try FileManager.default.createDirectory(at: archiveRoot.appendingPathComponent(clean, isDirectory: true), withIntermediateDirectories: false)
        } catch {
            throw FolderActionError.fileStepFailed(error.localizedDescription)
        }
        
        return list + [FilingCategory(id: makeID(), profileID: profileID, name: clean, checked: true, removed: false, source: .user)]
    }

    /// Renames the folder of category `id` to `newName` in each of `archiveRoots` that has it, all or nothing,
    /// and returns `list` with the new name.
    public static func rename(_ id: UUID, to newName: String, in list: [FilingCategory], archiveRoots: [URL]) throws -> [FilingCategory] {
        guard let old = list.first(where: { $0.id == id }) else { return list }
        
        let check = CategoryName.check(newName, in: list.filter { $0.id != id })
        let clean: String
        switch check {
        case .existing(let other):
            throw FolderActionError.nameInUse(other.name)
        case .notAllowed(let other):
            throw FolderActionError.nameInUse(other.name)
        case .new(let trimmed):
            clean = trimmed
        case .refused(let problem):
            throw FolderActionError.refused(problem)
        }
        
        let caseOnly = old.name.lowercased() == clean.lowercased()
        let roots = archiveRoots.filter { FileManager.default.fileExists(atPath: $0.appendingPathComponent(old.name).path) }
        
        // Check if folder already exists with new name (when not a case-only change)
        if !caseOnly {
            for root in roots {
                if FileManager.default.fileExists(atPath: root.appendingPathComponent(clean).path) {
                    throw FolderActionError.folderExists(clean)
                }
            }
        }
        
        var doneRoots: [URL] = []
        do {
            for root in roots {
                let oldPath = root.appendingPathComponent(old.name)
                let newPath = root.appendingPathComponent(clean)
                
                if caseOnly {
                    // For case-only changes, first move to a temporary name
                    let tempName = ".clerk-rename-" + UUID().uuidString
                    let tempPath = root.appendingPathComponent(tempName)
                    try FileManager.default.moveItem(at: oldPath, to: tempPath)
                    do {
                        try FileManager.default.moveItem(at: tempPath, to: newPath)
                    } catch {
                        // Do not leave the folder under its hidden temporary name.
                        try? FileManager.default.moveItem(at: tempPath, to: oldPath)
                        throw error
                    }
                } else {
                    try FileManager.default.moveItem(at: oldPath, to: newPath)
                }
                doneRoots.append(root)
            }
        } catch {
            // Undo any moves that were successful
            for root in doneRoots {
                let oldPath = root.appendingPathComponent(old.name)
                let newPath = root.appendingPathComponent(clean)
                try? FileManager.default.moveItem(at: newPath, to: oldPath)
            }
            throw FolderActionError.fileStepFailed(error.localizedDescription)
        }
        
        return list.map { category in
            if category.id == id {
                return FilingCategory(
                    id: category.id,
                    profileID: category.profileID,
                    name: clean,
                    checked: category.checked,
                    removed: category.removed,
                    source: category.source
                )
            } else {
                return category
            }
        }
    }

    /// Moves the folder of category `id` in `archiveRoot` to the Trash with `trash` when it holds no file,
    /// and returns `list` without the category.
    public static func remove(
        _ id: UUID,
        from list: [FilingCategory],
        archiveRoot: URL,
        trash: (URL) throws -> Void = { try FileManager.default.trashItem(at: $0, resultingItemURL: nil) }
    ) throws -> [FilingCategory] {
        guard let old = list.first(where: { $0.id == id }) else { return list }
        
        let folder = archiveRoot.appendingPathComponent(old.name, isDirectory: true)
        let rest = list.filter { $0.id != id }
        
        // If folder doesn't exist, just return the list without the category
        if !FileManager.default.fileExists(atPath: folder.path) {
            return rest
        }
        
        // Check if folder has files
        let contents = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
        if !contents.isEmpty {
            throw FolderActionError.hasFiles(old.name)
        }
        
        do {
            try trash(folder)
        } catch {
            throw FolderActionError.fileStepFailed(error.localizedDescription)
        }
        
        return rest
    }
}
