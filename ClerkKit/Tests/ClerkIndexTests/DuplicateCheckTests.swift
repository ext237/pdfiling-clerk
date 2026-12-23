// needs: swift
// run: swift test --package-path ClerkKit --filter DuplicateCheckTests
//
// Acceptance tests of CLERK-005-T04. Protected: the developer does not change this file.
// Covers CLERK-005-R17, R18, R19, R20, R21.

import ClerkIndex
import Foundation
import Testing

@Suite struct DuplicateCheckTests {

    private struct Setup {
        let folder: IndexTestFolder
        let root: URL
        let index: ArchiveIndex
        let profile = UUID()

        init() throws {
            folder = try IndexTestFolder()
            root = folder.url.appendingPathComponent("Archive")
            try FileManager.default.createDirectory(at: root.appendingPathComponent("Banks"), withIntermediateDirectories: true)
            index = try ArchiveIndex(url: folder.url.appendingPathComponent(ArchiveIndex.fileName))
        }

        /// Writes `bytes` to `path` below the root, and adds its entry.
        @discardableResult
        func file(_ path: String, _ bytes: String, profile: UUID? = nil, original: (String, Int64)? = nil) throws -> IndexEntry {
            let url = root.appendingPathComponent(path)
            try Data(bytes.utf8).write(to: url)
            let entry = IndexEntry(
                profileID: profile ?? self.profile, archivePath: path, byteSize: Int64(bytes.utf8.count), modifiedAt: 0,
                currentFingerprint: PDFFacts.sha256(of: url) ?? "", originalFingerprint: original?.0,
                originalByteSize: original?.1, pageCount: 1)
            try index.upsert(entry)
            return entry
        }

        func check(_ bytes: String, profile: UUID? = nil) throws -> IndexEntry? {
            let url = folder.url.appendingPathComponent("new.pdf")
            try Data(bytes.utf8).write(to: url)
            return try DuplicateCheck.match(
                fingerprint: PDFFacts.sha256(of: url) ?? "", byteSize: Int64(bytes.utf8.count),
                profileID: profile ?? self.profile, archiveRoot: root, in: index)
        }
    }

    @Test func anIdenticalPdfMatchesTheOldestEntryOfItsOwnProfile() throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        let first = try setup.file("Banks/first.pdf", "same bytes")
        try setup.file("Banks/second.pdf", "same bytes")
        try setup.file("Banks/other.pdf", "other byte")

        #expect(try setup.check("same bytes") == first)
        #expect(try setup.check("same bytez") == nil)
        #expect(try setup.check("same bytes", profile: UUID()) == nil)
    }

    @Test func aPdfMatchesTheOriginalFingerprintOfATaggedEntry() throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        let original = "the original"
        let source = setup.folder.url.appendingPathComponent("orig.pdf")
        try Data(original.utf8).write(to: source)
        let tagged = try setup.file(
            "Banks/tagged.pdf", "the original, with tags written",
            original: (PDFFacts.sha256(of: source) ?? "", Int64(original.utf8.count)))

        #expect(try setup.check(original) == tagged)
    }

    @Test func aMissingFileIsRemovedAndTheCheckGoesOn() throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        try setup.file("Banks/gone.pdf", "same bytes")
        let kept = try setup.file("Banks/kept.pdf", "same bytes")
        try FileManager.default.removeItem(at: setup.root.appendingPathComponent("Banks/gone.pdf"))

        #expect(try setup.check("same bytes") == kept)
        #expect(try setup.index.entry(profileID: setup.profile, path: "Banks/gone.pdf") == nil)
    }

    @Test func aChangedFileIsUpdatedAndDoesNotMatch() throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        try setup.file("Banks/edited.pdf", "same bytes")
        let edited = setup.root.appendingPathComponent("Banks/edited.pdf")
        try Data("edited now, longer".utf8).write(to: edited)

        #expect(try setup.check("same bytes") == nil)
        let entry = try setup.index.entry(profileID: setup.profile, path: "Banks/edited.pdf")
        #expect(entry?.currentFingerprint == PDFFacts.sha256(of: edited))
        #expect(entry?.byteSize == Int64("edited now, longer".utf8.count))
    }
}
