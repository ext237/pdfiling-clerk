// needs: swift
// run: swift test --package-path ClerkKit --filter IngestInsideArchiveTests
//
// CLERK-007-R39: an ingest folder inside the archive root is never a filing folder.

import ClerkEngine
import ClerkModel
import Foundation
import Testing

@Suite struct IngestInsideArchiveTests {

    /// archive/Banks and archive/Inbox, with Inbox as the ingest folder.
    private static func makeArchive(_ folder: EngineTestFolder) throws -> (archive: URL, ingest: URL) {
        let archive = folder.url.appendingPathComponent("Archive")
        let ingest = archive.appendingPathComponent("Inbox")
        for made in [archive.appendingPathComponent("Banks"), ingest] {
            try FileManager.default.createDirectory(at: made, withIntermediateDirectories: true)
        }
        return (archive, ingest)
    }

    @Test func theFolderListLeavesOutTheIngestFolder() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let (archive, ingest) = try Self.makeArchive(folder)

        #expect(FolderMirror.folderNames(in: archive) == ["Banks", "Inbox"])
        #expect(FolderMirror.folderNames(in: archive, excluding: ingest) == ["Banks"])
        // Case and a trailing slash do not matter.
        let other = URL(fileURLWithPath: archive.path + "/INBOX/", isDirectory: true)
        #expect(FolderMirror.folderNames(in: archive, excluding: other) == ["Banks"])
    }

    @Test func aScanRemovesACategoryForTheIngestFolder() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let (archive, ingest) = try Self.makeArchive(folder)
        let profileID = UUID()
        let stored = [FilingCategory(id: UUID(), profileID: profileID, name: "Inbox", checked: true, removed: false, source: .found)]

        let result = CategoryScan.scan(archiveRoot: archive, categories: stored, profileID: profileID, excluding: ingest)

        #expect(result.categories.map(\.name) == ["Banks"])
    }

    @Test func aPdfIsNeverFiledIntoTheIngestFolder() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let (archive, ingest) = try Self.makeArchive(folder)

        let problem = DestinationCheck.check(
            ingest.appendingPathComponent("new.pdf"), archiveRoot: archive, ingestFolder: ingest,
            categoryNames: ["Banks", "Inbox"], otherProfileFolders: [])
        #expect(problem == .outsideAllowedFolders)
        #expect(DestinationCheck.check(
            archive.appendingPathComponent("Banks/new.pdf"), archiveRoot: archive, ingestFolder: ingest,
            categoryNames: ["Banks", "Inbox"], otherProfileFolders: []) == nil)
    }
}
