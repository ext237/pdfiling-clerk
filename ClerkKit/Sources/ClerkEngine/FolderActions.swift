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
        let clean = try checkedName(name, excluding: [], from: list)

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

        let clean = try checkedName(newName, excluding: [id], from: list)

        let caseOnly = old.name.lowercased() == clean.lowercased()
        let roots = archiveRoots.filter { FileManager.default.fileExists(atPath: $0.appendingPathComponent(old.name).path) }

        try ensureDestinationIsAvailable(clean, in: roots, unless: caseOnly)
        try moveFolders(named: old.name, to: clean, in: roots, caseOnly: caseOnly)
        return renamedList(list, id: id, name: clean)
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

        if !FileManager.default.fileExists(atPath: folder.path) {
            return rest
        }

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

    /// Validates and normalizes a folder name against the relevant categories.
    private static func checkedName(_ name: String, excluding ids: [UUID], from list: [FilingCategory]) throws -> String {
        let check = CategoryName.check(name, in: list.filter { !ids.contains($0.id) })
        switch check {
        case .existing(let other), .notAllowed(let other):
            throw FolderActionError.nameInUse(other.name)
        case .new(let trimmed):
            return trimmed
        case .refused(let problem):
            throw FolderActionError.refused(problem)
        }
    }

    /// Rejects destinations that would collide with an existing folder.
    private static func ensureDestinationIsAvailable(_ name: String, in roots: [URL], unless exempt: Bool) throws {
        guard !exempt else { return }
        for root in roots where FileManager.default.fileExists(atPath: root.appendingPathComponent(name).path) {
            throw FolderActionError.folderExists(name)
        }
    }

    /// Moves folders and rolls back completed moves when a later move fails.
    private static func moveFolders(named oldName: String, to newName: String, in roots: [URL], caseOnly: Bool) throws {
        var doneRoots: [URL] = []
        do {
            for root in roots {
                try moveFolder(named: oldName, to: newName, in: root, caseOnly: caseOnly)
                doneRoots.append(root)
            }
        } catch {
            for root in doneRoots {
                try? FileManager.default.moveItem(at: root.appendingPathComponent(newName), to: root.appendingPathComponent(oldName))
            }
            throw FolderActionError.fileStepFailed(error.localizedDescription)
        }
    }

    /// Moves one folder, using a temporary name for case-only changes.
    private static func moveFolder(named oldName: String, to newName: String, in root: URL, caseOnly: Bool) throws {
        let oldPath = root.appendingPathComponent(oldName)
        let newPath = root.appendingPathComponent(newName)
        guard caseOnly else {
            try FileManager.default.moveItem(at: oldPath, to: newPath)
            return
        }
        let tempPath = root.appendingPathComponent(".clerk-rename-" + UUID().uuidString)
        try FileManager.default.moveItem(at: oldPath, to: tempPath)
        do {
            try FileManager.default.moveItem(at: tempPath, to: newPath)
        } catch {
            try? FileManager.default.moveItem(at: tempPath, to: oldPath)
            throw error
        }
    }

    /// Returns the category list with one category's name replaced.
    private static func renamedList(_ list: [FilingCategory], id: UUID, name: String) -> [FilingCategory] {
        list.map { category in
            guard category.id == id else { return category }
            return FilingCategory(id: category.id, profileID: category.profileID, name: name, checked: category.checked, removed: category.removed, source: category.source)
        }
    }
}
