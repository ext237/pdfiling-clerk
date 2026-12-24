import ClerkEngine
import ClerkIndex
import ClerkModel
import ClerkStorage
import Foundation

/// The folder names of a profile: the Folders page of Settings. CLERK-007-R01, R15, R21, R30, R32, R33, R34.
extension SettingsModel {

    /// The profile whose list `id` uses: its link source, or itself.
    public func folderOwner(of id: UUID) -> Profile? {
        guard let profile = profiles.first(where: { $0.profileID == id }) else {
            return nil
        }
        return profiles.first(where: { $0.profileID == profile.linkedProfileID }) ?? profile
    }

    /// The folder names of profile `id`, sorted by name, ignoring case.
    public func folders(of id: UUID) -> [FilingCategory] {
        (folderOwner(of: id)?.ownSettings.categories ?? [])
            .filter { !$0.removed }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// Looks at the folders of the archive roots again, and reads the saved list. Leaves `errorMessage` as it is.
    public func refreshFolders() async {
        await CategorySync.saveFoundFolders(containerURL: containerURL)
        try? await store.load()
        let saved = await store.profiles
        if saved != profiles {
            profiles = saved
        }
    }

    /// Adds a folder name to the list of profile `id`, and makes its folder. Returns true when it was added.
    public func addFolder(_ id: UUID, name: String) async -> Bool {
        await changeFolders(of: id) { owner, roots in
            try FolderActions.add(name, to: owner.ownSettings.categories, profileID: owner.profileID, archiveRoot: roots[0])
        }
    }

    /// Renames a folder name and its folder in each archive root that uses the list. Returns true when it was renamed.
    public func renameFolder(_ id: UUID, _ categoryID: UUID, to name: String) async -> Bool {
        if let refusal = runRefusal() {
            errorMessage = refusal
            return false
        }
        return await changeFolders(of: id) { owner, roots in
            try FolderActions.rename(categoryID, to: name, in: owner.ownSettings.categories, archiveRoots: roots)
        }
    }

    /// Removes a folder name, and moves its folder to the Trash when it is empty.
    public func removeFolder(_ id: UUID, _ categoryID: UUID) async {
        if let refusal = runRefusal() {
            errorMessage = refusal
            return
        }
        await changeFolders(of: id) { owner, roots in
            try FolderActions.remove(categoryID, from: owner.ownSettings.categories, archiveRoot: roots[0])
        }
        // CLERK-008 states: the rules of a removed folder are suspended until a new folder is assigned.
        try? RuleStore(url: containerURL.appendingPathComponent(RuleStore.fileName)).suspendRules(categoryID: categoryID)
    }

    /// Checks or unchecks a folder name. Only checked folders go to the model. CLERK-007-R05.
    public func setFolderChecked(_ id: UUID, _ categoryID: UUID, _ checked: Bool) async {
        await changeFolders(of: id) { owner, _ in
            owner.ownSettings.categories.map { category in
                var changed = category
                if category.id == categoryID {
                    changed.checked = checked
                }
                return changed
            }
        }
    }

    /// The text that the app shows for `error`.
    public static func message(for error: FolderActionError) -> String {
        switch error {
        case .refused(.empty):
            return "Enter a folder name."
        case .refused(.tooLong):
            return "Use at most \(CategoryName.maxLength) characters."
        case .refused(.unsafe):
            return "A folder name cannot have a slash or a colon, or start with a dot."
        case .refused(.privateData):
            return "A folder name cannot have long numbers or money amounts."
        case .refused(.reserved):
            return "PDFiling Clerk uses that folder name for its own folders."
        case .nameInUse(let name):
            return "\(name) is already in the list."
        case .folderExists(let name):
            return "A folder named \(name) already exists."
        case .hasFiles(let name):
            return "\(name) has files. Move them in Finder first, or uncheck it so that no new PDF goes there."
        case .fileStepFailed(let reason):
            return "The folder cannot be changed. \(reason)"
        }
    }

    /// The refusal while a run holds the run lock, or nil. CLERK-007-R21.
    private func runRefusal() -> String? {
        !RunLock.isHeld(containerURL: containerURL)
            ? nil : "PDFiling Clerk is filing. Wait until the current PDF is done, then try again."
    }

    /// Opens the archive roots that use the list of `id` (the owner's first), runs `change` on the owner's list,
    /// saves the new list, and reads the profiles. Returns true when it was saved.
    @discardableResult
    private func changeFolders(
        of id: UUID,
        _ change: (Profile, [URL]) throws -> [FilingCategory]
    ) async -> Bool {
        // Read the saved settings first, so a folder found since the last read is not lost.
        try? await store.load()
        profiles = await store.profiles
        guard let owner = folderOwner(of: id) else {
            errorMessage = Self.message(for: .profileNotFound(id))
            return false
        }
        let session = FolderAccessSession()
        defer { session.close() }
        guard let ownerRoot = session.open(owner.archiveRoot) else {
            errorMessage = Self.message(for: .fileStepFailed("PDFiling Clerk cannot open the archive root. Choose it again."))
            return false
        }
        let linked = profiles.filter { $0.linkedProfileID == owner.profileID }
        let roots = [ownerRoot] + linked.compactMap { session.open($0.archiveRoot) }
        return await perform {
            var settings = owner.ownSettings
            settings.categories = try change(owner, roots)
            _ = try await store.updateOwnSettings(profileID: owner.profileID, to: settings)
        }
    }
}
