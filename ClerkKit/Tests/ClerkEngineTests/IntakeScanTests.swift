// needs: swift
// run: swift test --package-path ClerkKit --filter IntakeScanTests
//
// Acceptance tests of CLERK-004-T02. Protected: the developer does not change this file.
// Covers CLERK-004-R01, R02, R05, R06, R08, R10, R11, R37. Automates CLERK-004-S02.
// Each test makes its folders in a new temporary folder.

import ClerkEngine
import Foundation
import Testing

@Suite struct IntakeScanTests {

    private static let now = Date()

    /// Writes a small PDF at `path` below `root`, with its modification time `age` seconds ago.
    @discardableResult
    private static func pdf(_ path: String, in root: URL, age: TimeInterval = 60) throws -> URL {
        let url = root.appendingPathComponent(path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("%PDF-1.7\n".utf8).write(to: url)
        try FileManager.default.setAttributes([.modificationDate: now.addingTimeInterval(-age)], ofItemAtPath: url.path)
        return url
    }

    private static func names(_ queue: [QueuedPDF]) -> [String] {
        queue.map(\.url.lastPathComponent)
    }

    // SUB1
    @Test func walkFindsPdfsAndSkipsReservedAndHiddenFiles() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let ingest = folder.url.appendingPathComponent("In")
        try Self.pdf("a.pdf", in: ingest)
        try Self.pdf("Sub/Deeper/b.PDF", in: ingest)
        try Self.pdf("c.txt", in: ingest)
        try Self.pdf(".clerk-staging-1.pdf", in: ingest)
        try Self.pdf("needs-review/d.pdf", in: ingest)
        try Self.pdf("Sub/password-protected/e.pdf", in: ingest)
        try Self.pdf("Needs Review/g.pdf", in: ingest)
        try Self.pdf("Password Protected/h.pdf", in: ingest)
        try Self.pdf("Skipped/f.pdf", in: ingest)
        let profile = ScanProfile(profileID: UUID(), ingestFolder: ingest, archiveRoot: folder.url.appendingPathComponent("Archive"))

        let found = IntakeScan.files(of: profile, skipFolders: [ingest.appendingPathComponent("Skipped")])

        #expect(Set(Self.names(found)) == ["a.pdf", "b.PDF"])
        #expect(found.allSatisfy { $0.profileID == profile.profileID })
    }

    // SUB1
    @Test func sharedRootGivesOnlyLoosePdfs() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let root = folder.url.appendingPathComponent("Root")
        try Self.pdf("a.pdf", in: root)
        try Self.pdf("Banks/b.pdf", in: root)
        let profile = ScanProfile(profileID: UUID(), ingestFolder: root, archiveRoot: root)

        #expect(Self.names(IntakeScan.files(of: profile, skipFolders: [])) == ["a.pdf"])
    }

    // SUB1
    @Test func linksAndAliasesAreNotFollowed() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let ingest = folder.url.appendingPathComponent("In")
        let elsewhere = folder.url.appendingPathComponent("Elsewhere")
        try Self.pdf("keep.pdf", in: ingest)
        let outside = try Self.pdf("outside.pdf", in: elsewhere)
        let manager = FileManager.default
        try manager.createSymbolicLink(at: ingest.appendingPathComponent("FolderLink"), withDestinationURL: elsewhere)
        try manager.createSymbolicLink(at: ingest.appendingPathComponent("link.pdf"), withDestinationURL: outside)
        let bookmark = try outside.bookmarkData(options: .suitableForBookmarkFile)
        try URL.writeBookmarkData(bookmark, to: ingest.appendingPathComponent("alias.pdf"))
        let profile = ScanProfile(profileID: UUID(), ingestFolder: ingest, archiveRoot: folder.url.appendingPathComponent("Archive"))

        #expect(Self.names(IntakeScan.files(of: profile, skipFolders: [])) == ["keep.pdf"])
    }

    // SUB2
    @Test func queueIsOldestFirstAndSkipsArchivesAndWaitingFiles() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let ingest = folder.url.appendingPathComponent("In")
        try Self.pdf("new.pdf", in: ingest, age: 10)
        try Self.pdf("old.pdf", in: ingest, age: 500)
        try Self.pdf("copying.pdf", in: ingest, age: 1)
        let held = try Self.pdf("held.pdf", in: ingest, age: 50)
        try Self.pdf("OtherArchive/filed.pdf", in: ingest, age: 50)
        let mine = ScanProfile(profileID: UUID(), ingestFolder: ingest, archiveRoot: folder.url.appendingPathComponent("Archive"))
        let other = ScanProfile(
            profileID: UUID(), ingestFolder: folder.url.appendingPathComponent("OtherIn"),
            archiveRoot: ingest.appendingPathComponent("OtherArchive"))

        let queue = IntakeScan.scan([mine, other], skipPaths: [held.path], now: Self.now)

        #expect(Self.names(queue) == ["old.pdf", "new.pdf"])
    }

    // SUB2
    @Test func pdfInTwoProfilesGoesToTheDeepestIngestFolder() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let outer = folder.url.appendingPathComponent("In")
        let inner = outer.appendingPathComponent("Family")
        try Self.pdf("top.pdf", in: outer, age: 100)
        try Self.pdf("Family/kid.pdf", in: outer, age: 50)
        let first = ScanProfile(profileID: UUID(), ingestFolder: outer, archiveRoot: folder.url.appendingPathComponent("A1"))
        let second = ScanProfile(profileID: UUID(), ingestFolder: inner, archiveRoot: folder.url.appendingPathComponent("A2"))

        let queue = IntakeScan.scan([first, second], skipPaths: [], now: Self.now)

        #expect(Self.names(queue) == ["top.pdf", "kid.pdf"])
        #expect(queue.map(\.profileID) == [first.profileID, second.profileID])
    }
}
