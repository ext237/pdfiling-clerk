// The list mirrors the folders of the archive root. Covers CLERK-007-R30, R31.

import ClerkApp
import ClerkModel
import ClerkStorage
import Foundation
import Testing

@Suite struct CategorySyncMirrorTests {

    private static func setUp() async throws -> (root: URL, container: URL, archive: URL) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("CategorySyncMirrorTests-\(UUID().uuidString)", isDirectory: true)
        let container = root.appendingPathComponent("Container")
        let inbox = root.appendingPathComponent("Inbox")
        let archive = root.appendingPathComponent("Archive")
        for url in [container, inbox, archive] {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        let bookmarks = FolderBookmarks()
        _ = try await SettingsStore(containerURL: container).addProfile(ProfileDraft(
            name: "Home", ingestFolder: try bookmarks.folderRef(for: inbox),
            archiveRoot: try bookmarks.folderRef(for: archive), linkedProfileID: nil))
        return (root, container, archive)
    }

    private static func settings(_ container: URL) throws -> ProfileSettings {
        try #require(try SettingsReader(containerURL: container).profiles().first).ownSettings
    }

    private static func folders(_ archive: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: archive.path)) ?? []).sorted()
    }

    @Test func theFirstLookAtAnEmptyArchiveMakesTheStarterFolders() async throws {
        let setup = try await Self.setUp()
        defer { try? FileManager.default.removeItem(at: setup.root) }

        await CategorySync.saveFoundFolders(containerURL: setup.container)

        let saved = try Self.settings(setup.container)
        #expect(saved.foldersMade == true)
        #expect(Self.folders(setup.archive) == FilingCategory.starterCategoryNames.sorted())
        #expect(saved.categories.map(\.name) == FilingCategory.starterCategoryNames.sorted())
    }

    @Test func aFolderDeletedOrRenamedInFinderChangesTheList() async throws {
        let setup = try await Self.setUp()
        defer { try? FileManager.default.removeItem(at: setup.root) }
        await CategorySync.saveFoundFolders(containerURL: setup.container)

        let files = FileManager.default
        try files.moveItem(at: setup.archive.appendingPathComponent("Gas"), to: setup.archive.appendingPathComponent("Heating"))
        try files.removeItem(at: setup.archive.appendingPathComponent("Water"))
        await CategorySync.saveFoundFolders(containerURL: setup.container)

        let names = try Self.settings(setup.container).categories.map(\.name)
        #expect(names.contains("Heating"))
        #expect(!names.contains("Gas"))
        #expect(!names.contains("Water"))
        #expect(names.count == FilingCategory.starterCategoryNames.count - 1)
    }

    /// An archive emptied of every folder gets the starter folders, not the folders that were deleted.
    @Test func anArchiveEmptiedOfEveryFolderGetsTheStarterFoldersAgain() async throws {
        let setup = try await Self.setUp()
        defer { try? FileManager.default.removeItem(at: setup.root) }
        await CategorySync.saveFoundFolders(containerURL: setup.container)
        let files = FileManager.default
        for name in Self.folders(setup.archive) {
            try files.removeItem(at: setup.archive.appendingPathComponent(name))
        }
        try files.createDirectory(at: setup.archive.appendingPathComponent("Pets"), withIntermediateDirectories: false)
        await CategorySync.saveFoundFolders(containerURL: setup.container)
        try files.removeItem(at: setup.archive.appendingPathComponent("Pets"))

        await CategorySync.saveFoundFolders(containerURL: setup.container)

        #expect(Self.folders(setup.archive) == FilingCategory.starterCategoryNames.sorted())
        #expect(try Self.settings(setup.container).categories.map(\.name) == FilingCategory.starterCategoryNames.sorted())
    }

    @Test func aMissingArchiveRootChangesNothing() async throws {
        let setup = try await Self.setUp()
        defer { try? FileManager.default.removeItem(at: setup.root) }
        await CategorySync.saveFoundFolders(containerURL: setup.container)
        let before = try Self.settings(setup.container)

        try FileManager.default.removeItem(at: setup.archive)
        await CategorySync.saveFoundFolders(containerURL: setup.container)

        #expect(try Self.settings(setup.container) == before)
    }

    @Test func anUnreadableArchiveRootKeepsTheListAndItsCheckmarks() async throws {
        let setup = try await Self.setUp()
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: setup.archive.path)
            try? FileManager.default.removeItem(at: setup.root)
        }
        await CategorySync.saveFoundFolders(containerURL: setup.container)
        let before = try Self.settings(setup.container)

        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: setup.archive.path)
        await CategorySync.saveFoundFolders(containerURL: setup.container)

        #expect(try Self.settings(setup.container) == before)
    }
}
