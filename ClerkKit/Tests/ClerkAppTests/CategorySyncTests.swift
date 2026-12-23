// Tests of the CLERK-004/006 milestone review: found and new categories are saved. Covers CLERK-007-R11, R19.

import ClerkApp
import ClerkModel
import ClerkStorage
import Foundation
import Testing

@Suite struct CategorySyncTests {

    private static func setUp() async throws -> (root: URL, container: URL, archive: URL) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("CategorySyncTests-\(UUID().uuidString)", isDirectory: true)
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

    private static func categories(_ container: URL) throws -> [FilingCategory] {
        try #require(try SettingsReader(containerURL: container).profiles().first).ownSettings.categories
    }

    @Test func aFolderAddedInTheArchiveIsSaved() async throws {
        let setup = try await Self.setUp()
        defer { try? FileManager.default.removeItem(at: setup.root) }
        try FileManager.default.createDirectory(
            at: setup.archive.appendingPathComponent("Pets"), withIntermediateDirectories: true)

        await CategorySync.saveFoundFolders(containerURL: setup.container)

        let pets = try Self.categories(setup.container).filter { $0.name == "Pets" }
        #expect(pets.count == 1)
        #expect(pets.first?.source == .found)
        #expect(pets.first?.checked == true)
    }

    @Test func aNewCategoryOfTheModelIsSavedOnce() async throws {
        let setup = try await Self.setUp()
        defer { try? FileManager.default.removeItem(at: setup.root) }
        let before = try Self.categories(setup.container).count

        await CategorySync.saveNewCategory("Cars", profileName: "Home", containerURL: setup.container)
        await CategorySync.saveNewCategory("cars", profileName: "Home", containerURL: setup.container)

        let after = try Self.categories(setup.container)
        #expect(after.count == before + 1)
        #expect(after.last?.name == "Cars")
        #expect(after.last?.source == .model)
    }
}
