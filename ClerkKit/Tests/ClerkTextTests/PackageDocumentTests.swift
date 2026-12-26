// needs: swift
// run: swift test --package-path ClerkKit --filter PackageDocumentTests
//
// CLERK-015-T11. Covers CLERK-015-R10, R11. Written with the supervisor's wiring.

import AppKit
import ClerkModel
import ClerkText
import Foundation
import Testing

@MainActor
@Suite struct PackageDocumentTests {
    private static func attachments(_ text: NSAttributedString) -> Int {
        var count = 0
        text.enumerateAttribute(.attachment, in: NSRange(location: 0, length: text.length)) { value, _, _ in
            if value != nil { count += 1 }
        }
        return count
    }

    @Test func rtfdAndWebArchivesAreTextDocuments() {
        #expect(ConvertibleKind.kind(ofExtension: "RTFD") == .document)
        #expect(ConvertibleKind.kind(ofExtension: "webarchive") == .document)
        #expect(ConvertibleKind.packageExtensions == ["rtfd"])
    }

    @Test func anRtfdDocumentKeepsItsTextAndPicture() throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Letter.rtfd")
        try WebArchiveSample.writeRTFD("Dear customer, your bill is ready.", to: url)

        let text = try #require(DocumentText.read(url))
        #expect(text.string.contains("your bill is ready"))
        #expect(Self.attachments(text) == 1)
        #expect(FileSize.bytes(of: url) > WebArchiveSample.pixel.count)
    }

    @Test func aWebArchiveShowsItsSavedPicturesButNoOutsideOne() throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Order.webarchive")
        try WebArchiveSample.archive().write(to: url)

        let text = try #require(DocumentText.read(url))
        #expect(text.string.contains("Order 1234"))
        #expect(text.string.contains("Total $12"))
        #expect(Self.attachments(text) == 2)
    }

    @Test func aFileSizeIsItsBytes() throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("a.txt")
        try Data(repeating: 65, count: 1234).write(to: url)

        #expect(FileSize.bytes(of: url) == 1234)
        #expect(FileSize.bytes(of: folder.appendingPathComponent("missing.txt")) == 0)
    }
}
