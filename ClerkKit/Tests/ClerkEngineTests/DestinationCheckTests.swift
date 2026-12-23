// needs: swift
// run: swift test --package-path ClerkKit --filter DestinationCheckTests
//
// Acceptance tests of CLERK-004-T06. Protected: the developer does not change this file.
// Covers CLERK-004-R17, CLERK-004-R18, CLERK-004-R33. Automates the destination part of CLERK-004-S01 and S03.
// Each test makes its folders in a new temporary folder.

import ClerkEngine
import Foundation
import Testing

@Suite struct DestinationCheckTests {

    /// root/Archive/Banks, root/In, root/Other, and root/Elsewhere.
    private struct Layout {
        let root: URL
        var archive: URL { root.appendingPathComponent("Archive") }
        var ingest: URL { root.appendingPathComponent("In") }
        var other: URL { root.appendingPathComponent("Other") }
        var elsewhere: URL { root.appendingPathComponent("Elsewhere") }

        init() throws {
            root = FileManager.default.temporaryDirectory
                .appendingPathComponent("DestinationCheckTests-\(UUID().uuidString)", isDirectory: true)
            for folder in [archive.appendingPathComponent("Banks"), ingest, other, elsewhere] {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            }
        }

        func remove() {
            try? FileManager.default.removeItem(at: root)
        }

        func check(_ destination: URL) -> DestinationProblem? {
            DestinationCheck.check(
                destination, archiveRoot: archive, ingestFolder: ingest,
                categoryNames: ["Banks", "Taxes", "Linked", "Away"], otherProfileFolders: [other])
        }
    }

    @Test func categoryAndReservedFoldersAreAllowed() throws {
        let layout = try Layout()
        defer { layout.remove() }

        #expect(layout.check(layout.archive.appendingPathComponent("Banks/new.pdf")) == nil)
        #expect(layout.check(layout.archive.appendingPathComponent("banks/new.pdf")) == nil)
        // A category folder that does not exist yet is allowed: the engine creates it.
        #expect(layout.check(layout.archive.appendingPathComponent("Taxes/new.pdf")) == nil)
        #expect(layout.check(layout.ingest.appendingPathComponent("needs-review/new.pdf")) == nil)
        #expect(layout.check(layout.ingest.appendingPathComponent("Possible Duplicates/new.pdf")) == nil)
        #expect(layout.check(layout.ingest.appendingPathComponent("password-protected/new.pdf")) == nil)
    }

    @Test func otherPlacesAreRefused() throws {
        let layout = try Layout()
        defer { layout.remove() }
        let refused = [
            layout.archive.appendingPathComponent("new.pdf"),
            layout.archive.appendingPathComponent("Pets/new.pdf"),
            layout.archive.appendingPathComponent("Banks/Sub/new.pdf"),
            layout.archive.appendingPathComponent("Banks/../../Elsewhere/new.pdf"),
            layout.archive.appendingPathComponent("Banks/.hidden.pdf"),
            layout.archive.appendingPathComponent("Banks/new.txt"),
            layout.ingest.appendingPathComponent("new.pdf"),
            layout.ingest.appendingPathComponent("Banks/new.pdf"),
            layout.ingest.appendingPathComponent("Sub/needs-review/new.pdf"),
            layout.elsewhere.appendingPathComponent("new.pdf"),
        ]
        for url in refused {
            #expect(layout.check(url) == .outsideAllowedFolders, "\(url.path)")
        }
    }

    @Test func linksAreResolvedBeforeTheCheck() throws {
        let layout = try Layout()
        defer { layout.remove() }
        let manager = FileManager.default
        try manager.createSymbolicLink(at: layout.archive.appendingPathComponent("Linked"), withDestinationURL: layout.other)
        try manager.createSymbolicLink(at: layout.archive.appendingPathComponent("Away"), withDestinationURL: layout.elsewhere)

        #expect(layout.check(layout.archive.appendingPathComponent("Linked/new.pdf")) == .otherProfile)
        #expect(layout.check(layout.other.appendingPathComponent("new.pdf")) == .otherProfile)
        #expect(layout.check(layout.archive.appendingPathComponent("Away/new.pdf")) == .outsideAllowedFolders)
    }

    @Test func noStepOverwritesAFile() throws {
        let layout = try Layout()
        defer { layout.remove() }
        let manager = FileManager.default
        let existing = layout.archive.appendingPathComponent("Banks/old.pdf")
        try Data("%PDF-1.7".utf8).write(to: existing)
        let ghost = layout.archive.appendingPathComponent("Banks/ghost.pdf")
        try manager.createSymbolicLink(at: ghost, withDestinationURL: layout.root.appendingPathComponent("missing.pdf"))

        #expect(layout.check(existing) == .exists)
        #expect(layout.check(layout.archive.appendingPathComponent("Banks/OLD.pdf")) == .exists)
        #expect(layout.check(ghost) == .exists)
    }
}
