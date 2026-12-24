// run: swift test --package-path ClerkKit --filter FolderMirrorTests
//
// Acceptance tests of CLERK-007-T06. Covers CLERK-007-R30, CLERK-007-R31.

import ClerkEngine
import ClerkModel
import Foundation
import Testing

@Suite struct FolderMirrorTests {

    private static let profileID = UUID()

    private static func category(_ name: String, checked: Bool = true, removed: Bool = false) -> FilingCategory {
        FilingCategory(id: UUID(), profileID: profileID, name: name, checked: checked, removed: removed, source: .starter)
    }

    private static func makeFolders(_ names: [String], in root: URL) throws {
        for name in names {
            try FileManager.default.createDirectory(at: root.appendingPathComponent(name), withIntermediateDirectories: true)
        }
    }

    private static func folders(in root: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: root.path)) ?? []).sorted()
    }

    @Test func folderNamesListsTheUsableTopLevelFoldersSorted() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        try Self.makeFolders(["water", "Banks", "Banks/Old", ".hidden", "needs-review", "Acct 1234567"], in: folder.url)
        try Data("x".utf8).write(to: folder.url.appendingPathComponent("note.txt"))
        try FileManager.default.createSymbolicLink(
            at: folder.url.appendingPathComponent("Link"), withDestinationURL: folder.url.appendingPathComponent("Banks"))

        #expect(FolderMirror.folderNames(in: folder.url) == ["Acct 1234567", "Banks", "water"])
        #expect(FolderMirror.folderNames(in: folder.url.appendingPathComponent("Missing")).isEmpty)
    }

    @Test func mergeKeepsTheStateOfEachFolderDropsMissingOnesAndAddsNewOnes() {
        let banks = Self.category("Banks", checked: false)
        let water = Self.category("Water", removed: true)
        let taxes = Self.category("Taxes")
        let newID = UUID()

        let merged = FolderMirror.merge(
            folderNames: ["banks", "Pets", "Water"], stored: [taxes, water, banks], profileID: Self.profileID, makeID: { newID })

        #expect(merged == [
            FilingCategory(id: banks.id, profileID: Self.profileID, name: "banks", checked: false, removed: false, source: .starter),
            FilingCategory(id: newID, profileID: Self.profileID, name: "Pets", checked: true, removed: false, source: .found),
            FilingCategory(id: water.id, profileID: Self.profileID, name: "Water", checked: true, removed: false, source: .starter),
        ])
    }

    @Test func starterFoldersAreMadeOnlyInAnArchiveRootWithNoFolder() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let stored = [Self.category("Banks"), Self.category("Gas", removed: true), Self.category("Water", checked: false)]

        #expect(try FolderMirror.makeStarterFolders(for: stored, in: folder.url) == ["Banks", "Water"])
        #expect(Self.folders(in: folder.url) == ["Banks", "Water"])
        #expect(try FolderMirror.makeStarterFolders(for: [Self.category("Taxes")], in: folder.url).isEmpty)
        #expect(Self.folders(in: folder.url) == ["Banks", "Water"])
    }

    @Test func withNoUsableStoredFolderTheStarterFoldersAreMade() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }

        let made = try FolderMirror.makeStarterFolders(for: [Self.category("Gas", removed: true)], in: folder.url)

        #expect(made == FilingCategory.starterCategoryNames)
        #expect(Self.folders(in: folder.url) == FilingCategory.starterCategoryNames.sorted())
    }

    @Test func anArchiveRootWithItsOwnFoldersGetsNoStarterFolder() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        try Self.makeFolders(["Old Bills", ".hidden"], in: folder.url)

        #expect(try FolderMirror.makeStarterFolders(for: [Self.category("Banks")], in: folder.url).isEmpty)
        #expect(Self.folders(in: folder.url) == [".hidden", "Old Bills"])
    }
}
