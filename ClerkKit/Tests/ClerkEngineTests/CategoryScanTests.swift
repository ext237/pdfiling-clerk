// needs: swift
// run: swift test --package-path ClerkKit --filter CategoryScanTests
//
// Acceptance tests of CLERK-007-T05. Protected: the developer does not change this file.
// Covers CLERK-007-R19, CLERK-007-R20, CLERK-007-R26.

import ClerkEngine
import ClerkModel
import Foundation
import Testing

@Suite struct CategoryScanTests {

    private static let profileID = UUID()

    private static func category(_ name: String, checked: Bool = true, removed: Bool = false) -> FilingCategory {
        FilingCategory(id: UUID(), profileID: profileID, name: name, checked: checked, removed: removed, source: .starter)
    }

    private static func makeFolders(_ names: [String], in root: URL) throws {
        for name in names {
            try FileManager.default.createDirectory(
                at: root.appendingPathComponent(name), withIntermediateDirectories: true)
        }
    }

    @Test func newFoldersBecomeCheckedFoundCategories() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        try Self.makeFolders(["Pets", "Banks", "Car"], in: folder.url)
        try Data("x".utf8).write(to: folder.url.appendingPathComponent("Loose.pdf"))
        let banks = Self.category("Banks")
        let fixedID = UUID()

        let result = CategoryScan.scan(
            archiveRoot: folder.url, categories: [banks], profileID: Self.profileID, makeID: { fixedID })

        #expect(result.categories.count == 3)
        #expect(result.categories.first == banks)
        let added = Array(result.categories.dropFirst())
        #expect(added.map(\.name) == ["Car", "Pets"])
        for category in added {
            #expect(category.id == fixedID)
            #expect(category.profileID == Self.profileID)
            #expect(category.checked)
            #expect(!category.removed)
            #expect(category.source == .found)
        }
        #expect(result.skippedFolders.isEmpty)
    }

    @Test func aScanKeepsTheStateOfEachCategory() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        try Self.makeFolders(["water", "GAS", "Banks"], in: folder.url)
        let categories = [Self.category("Banks"), Self.category("Water", checked: false), Self.category("Gas", removed: true)]

        let result = CategoryScan.scan(archiveRoot: folder.url, categories: categories, profileID: Self.profileID)

        #expect(result.categories == categories)
        #expect(result.skippedFolders.isEmpty)
    }

    @Test func unsafeReservedHiddenAndLinkedFoldersAreNotAdded() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let longName = String(repeating: "a", count: 61)
        try Self.makeFolders(["needs-review", "Possible Duplicates", ".hidden", longName, "Receipts"], in: folder.url)
        let target = try EngineTestFolder()
        defer { target.remove() }
        try FileManager.default.createSymbolicLink(
            at: folder.url.appendingPathComponent("Linked"), withDestinationURL: target.url)

        let result = CategoryScan.scan(archiveRoot: folder.url, categories: [], profileID: Self.profileID)

        #expect(result.categories.map(\.name) == ["Receipts"])
        #expect(result.skippedFolders == [longName, "Possible Duplicates", "needs-review"].sorted())
    }

    @Test func aMissingArchiveRootChangesNothing() {
        let missing = FileManager.default.temporaryDirectory.appendingPathComponent("missing-\(UUID().uuidString)")
        let categories = [Self.category("Banks")]

        let result = CategoryScan.scan(archiveRoot: missing, categories: categories, profileID: Self.profileID)

        #expect(result == CategoryScanResult(categories: categories, skippedFolders: []))
    }
}
