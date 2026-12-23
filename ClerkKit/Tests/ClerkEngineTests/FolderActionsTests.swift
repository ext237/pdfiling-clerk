// run: swift test --package-path ClerkKit --filter FolderActionsTests
//
// Acceptance tests of CLERK-007-T08. Covers CLERK-007-R15, R16, R17, R25, R32, R33.

import ClerkEngine
import ClerkModel
import Foundation
import Testing

@Suite struct FolderActionsTests {

    private static let profileID = UUID()

    private static func category(_ name: String) -> FilingCategory {
        FilingCategory(id: UUID(), profileID: profileID, name: name, checked: true, removed: false, source: .found)
    }

    private static func folders(in root: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: root.path)) ?? []).filter { !$0.hasPrefix(".") }.sorted()
    }

    private static func makeFolder(_ name: String, in root: URL) throws {
        try FileManager.default.createDirectory(at: root.appendingPathComponent(name), withIntermediateDirectories: true)
    }

    @Test func addMakesTheFolderAndAddsACheckedUserCategory() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let banks = Self.category("Banks")
        let newID = UUID()

        let list = try FolderActions.add(
            "  Pets ", to: [banks], profileID: Self.profileID, archiveRoot: folder.url, makeID: { newID })

        #expect(list == [banks, FilingCategory(id: newID, profileID: Self.profileID, name: "Pets", checked: true, removed: false, source: .user)])
        #expect(Self.folders(in: folder.url) == ["Pets"])
    }

    @Test func addRefusesABadNameOrANameInUseAndMakesNoFolder() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let list = [Self.category("Bank")]

        #expect(throws: FolderActionError.nameInUse("Bank")) {
            try FolderActions.add("Bank Documents", to: list, profileID: Self.profileID, archiveRoot: folder.url)
        }
        #expect(throws: FolderActionError.refused(.reserved)) {
            try FolderActions.add("needs-review", to: list, profileID: Self.profileID, archiveRoot: folder.url)
        }
        #expect(throws: FolderActionError.refused(.unsafe)) {
            try FolderActions.add("a/b", to: list, profileID: Self.profileID, archiveRoot: folder.url)
        }
        #expect(Self.folders(in: folder.url).isEmpty)
    }

    @Test func renameRenamesTheFolderInEachArchiveRootThatHasIt() throws {
        let first = try EngineTestFolder()
        let second = try EngineTestFolder()
        defer { first.remove(); second.remove() }
        let water = Self.category("water")
        try Self.makeFolder("water", in: first.url)
        try Data("x".utf8).write(to: first.url.appendingPathComponent("water/bill.pdf"))

        let cased = try FolderActions.rename(water.id, to: "Water", in: [water], archiveRoots: [first.url, second.url])
        #expect(cased.map(\.name) == ["Water"])
        #expect(Self.folders(in: first.url) == ["Water"])
        #expect(Self.folders(in: second.url).isEmpty)

        let renamed = try FolderActions.rename(water.id, to: "Utilities", in: cased, archiveRoots: [first.url, second.url])
        #expect(renamed.map(\.name) == ["Utilities"])
        #expect(renamed.first?.id == water.id)
        #expect(Self.folders(in: first.url) == ["Utilities"])
        #expect(FileManager.default.fileExists(atPath: first.url.appendingPathComponent("Utilities/bill.pdf").path))
    }

    @Test func renameRefusesAnExistingFolderOrNameAndMovesNothing() throws {
        let first = try EngineTestFolder()
        let second = try EngineTestFolder()
        defer { first.remove(); second.remove() }
        let water = Self.category("Water")
        let gas = Self.category("Gas")
        for root in [first.url, second.url] {
            try Self.makeFolder("Water", in: root)
        }
        try Self.makeFolder("Utilities", in: second.url)

        #expect(throws: FolderActionError.folderExists("Utilities")) {
            try FolderActions.rename(water.id, to: "Utilities", in: [water, gas], archiveRoots: [first.url, second.url])
        }
        #expect(throws: FolderActionError.nameInUse("Gas")) {
            try FolderActions.rename(water.id, to: "gas", in: [water, gas], archiveRoots: [first.url, second.url])
        }
        #expect(Self.folders(in: first.url) == ["Water"])
        #expect(Self.folders(in: second.url) == ["Utilities", "Water"])
    }

    @Test func removeTrashesAnEmptyFolderAndRefusesAFolderWithFiles() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let pets = Self.category("Pets")
        let banks = Self.category("Banks")
        try Self.makeFolder("Pets", in: folder.url)
        try Data().write(to: folder.url.appendingPathComponent("Pets/.DS_Store"))
        try Self.makeFolder("Banks", in: folder.url)
        try Data("x".utf8).write(to: folder.url.appendingPathComponent("Banks/statement.pdf"))
        var trashed: [String] = []
        let trash: (URL) throws -> Void = { url in
            trashed.append(url.lastPathComponent)
            try FileManager.default.removeItem(at: url)
        }

        let list = try FolderActions.remove(pets.id, from: [pets, banks], archiveRoot: folder.url, trash: trash)
        #expect(list == [banks])
        #expect(trashed == ["Pets"])

        #expect(throws: FolderActionError.hasFiles("Banks")) {
            try FolderActions.remove(banks.id, from: list, archiveRoot: folder.url, trash: trash)
        }
        #expect(Self.folders(in: folder.url) == ["Banks"])
    }

    @Test func removingANameWithNoFolderOnlyDropsIt() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let pets = Self.category("Pets")

        let list = try FolderActions.remove(pets.id, from: [pets], archiveRoot: folder.url, trash: { _ in Issue.record("no trash") })
        #expect(list.isEmpty)
    }
}
