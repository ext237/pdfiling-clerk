// needs: swift
// run: swift test --package-path ClerkKit --filter SearchArchiveModelTests
//
// Covers CLERK-010-R03, R13, R19, R20.

import ClerkApp
import ClerkIndex
import Foundation
import Testing

@MainActor @Suite struct SearchArchiveModelTests {

    nonisolated private static let home = ProfileChoice(id: UUID(), name: "Home")
    nonisolated private static let work = ProfileChoice(id: UUID(), name: "Work")

    @Test func theFiltersAndTheTextMakeTheQueryAndTheSearchShowsItsResults() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("SearchModel-\(UUID().uuidString)")
        let archive = folder.appendingPathComponent("Archive/Banks")
        try FileManager.default.createDirectory(at: archive, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data("pdf".utf8).write(to: archive.appendingPathComponent("a.pdf"))
        let index = try ArchiveIndex(url: folder.appendingPathComponent(ArchiveIndex.fileName))
        for path in ["Banks/a.pdf", "Banks/gone.pdf"] {
            try index.upsert(IndexEntry(
                profileID: Self.home.id, archivePath: path, byteSize: 1, modifiedAt: 0, currentFingerprint: "aa",
                pageCount: 1))
        }
        try index.upsert(IndexEntry(
            profileID: Self.work.id, archivePath: "Banks/w.pdf", byteSize: 1, modifiedAt: 0, currentFingerprint: "aa",
            pageCount: 1))
        let root = folder.appendingPathComponent("Archive")
        let model = SearchArchiveModel(index: index) {
            SearchSource(profiles: [Self.home, Self.work], folders: ["Banks"], roots: [Self.home.id: root])
        }
        model.reload()

        model.text = "pdf"
        model.toggleProfile(Self.home.id)
        model.toggleFolder("Banks")
        #expect(model.query == SearchQuery(text: "pdf", profileIDs: [Self.home.id], categories: ["Banks"]))
        await model.runSearch()
        #expect(model.searched)
        #expect(model.hits.map(\.entry.archivePath) == ["Banks/a.pdf", "Banks/gone.pdf"])

        #expect(model.locate(model.hits[0]) == .file(root.appendingPathComponent("Banks/a.pdf")))
        #expect(model.locate(model.hits[1]) == .problem(SearchArchiveModel.movedMessage))
        #expect(model.message == nil)
        #expect(model.fileURL(model.hits[1]) == nil)
        #expect(model.message == SearchArchiveModel.movedMessage)

        model.toggleProfile(Self.home.id)
        model.toggleProfile(Self.work.id)
        await model.runSearch()
        #expect(model.locate(model.hits[0]) == .problem("The archive of Work is not available."))
    }

    @Test func noIndexGivesNoResults() async {
        let model = SearchArchiveModel(index: nil) { SearchSource(profiles: [], folders: [], roots: [:]) }
        model.text = "a"
        await model.runSearch()
        #expect(model.searched)
        #expect(model.hits.isEmpty)
    }
}
