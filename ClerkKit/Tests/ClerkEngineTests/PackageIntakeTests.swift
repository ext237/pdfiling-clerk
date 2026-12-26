// needs: swift
// run: swift test --package-path ClerkKit --filter "PackageFingerprintTests|PackageIntakeTests"
//
// CLERK-015-T13, T14. Covers CLERK-015-R11. Protected: the developer does not change this file.

import ClerkEngine
import Foundation
import Testing

/// Writes a folder document at `url` with the files `contents`, by name.
private func package(_ url: URL, _ contents: [String: String], age: TimeInterval = 60) throws {
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    for (name, text) in contents {
        let file = url.appendingPathComponent(name)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: file)
    }
    let date = Date().addingTimeInterval(-age)
    try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: url.path)
}

@Suite struct PackageFingerprintTests {
    @Test func aFolderDocumentHasAFingerprintOfAllItsFiles() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let first = folder.url.appendingPathComponent("a.rtfd")
        let same = folder.url.appendingPathComponent("b.rtfd")
        let changed = folder.url.appendingPathComponent("c.rtfd")
        let renamed = folder.url.appendingPathComponent("d.rtfd")
        try package(first, ["TXT.rtf": "{\\rtf1 Hello}", "pixel.png": "PNG"])
        try package(same, ["pixel.png": "PNG", "TXT.rtf": "{\\rtf1 Hello}"])
        try package(changed, ["TXT.rtf": "{\\rtf1 Hello}", "pixel.png": "PNG2"])
        try package(renamed, ["TXT.rtf": "{\\rtf1 Hello}", "other.png": "PNG"])

        let hash = try #require(FileSteps.sha256(of: first))
        #expect(hash.count == 64)
        #expect(FileSteps.sha256(of: same) == hash)
        #expect(FileSteps.sha256(of: changed) != hash)
        #expect(FileSteps.sha256(of: renamed) != hash)
    }

    @Test func aFolderInsideIsPartOfTheFingerprint() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let flat = folder.url.appendingPathComponent("a.rtfd")
        let nested = folder.url.appendingPathComponent("b.rtfd")
        try package(flat, ["TXT.rtf": "x", "pic.png": "y"])
        try package(nested, ["TXT.rtf": "x", "Pictures/pic.png": "y"])

        #expect(FileSteps.sha256(of: flat) != nil)
        #expect(FileSteps.sha256(of: flat) != FileSteps.sha256(of: nested))
    }
}

@Suite struct PackageIntakeTests {
    private static func names(in ingest: URL, archive: URL, extensions: Set<String>) -> [String] {
        let profile = ScanProfile(profileID: UUID(), ingestFolder: ingest, archiveRoot: archive, extensions: extensions)
        return IntakeScan.files(of: profile, skipFolders: []).map(\.url.lastPathComponent).sorted()
    }

    @Test func anRtfdFolderIsQueuedAsOneFile() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let ingest = folder.url.appendingPathComponent("In")
        try package(ingest.appendingPathComponent("Letter.RTFD"), ["TXT.rtf": "{\\rtf1 Hi}"])
        try package(ingest.appendingPathComponent("Sub/Note.rtfd"), ["TXT.rtf": "{\\rtf1 Hi}"])
        try package(ingest.appendingPathComponent("Plain folder"), ["inside.rtf": "{\\rtf1 Hi}"])

        let found = Self.names(in: ingest, archive: folder.url.appendingPathComponent("Archive"), extensions: ["pdf", "rtf", "rtfd"])

        #expect(found == ["Letter.RTFD", "Note.rtfd", "inside.rtf"])
    }

    @Test func anRtfdFolderIsSkippedWhenRtfdIsNotOn() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let ingest = folder.url.appendingPathComponent("In")
        try package(ingest.appendingPathComponent("Letter.rtfd"), ["TXT.rtf": "{\\rtf1 Hi}"])

        #expect(Self.names(in: ingest, archive: folder.url.appendingPathComponent("Archive"), extensions: ["pdf", "rtf"]).isEmpty)
    }

    @Test func anRtfdFolderIsQueuedWhenTheIngestFolderIsTheArchiveRoot() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        try package(folder.url.appendingPathComponent("Letter.rtfd"), ["TXT.rtf": "{\\rtf1 Hi}"])

        #expect(Self.names(in: folder.url, archive: folder.url, extensions: ["pdf", "rtfd"]) == ["Letter.rtfd"])
    }
}
