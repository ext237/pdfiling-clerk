// needs: swift
// run: swift test --package-path ClerkKit --filter WebArchive
//
// CLERK-015-T12-SUB1, SUB2. Covers CLERK-015-R10. Protected: the developer does not change this file.

import ClerkText
import Foundation
import Testing

@Suite struct WebArchiveReadTests {
    @Test func theSavedPageAndItsPicturesAreRead() throws {
        let archive = try #require(WebArchive.read(try WebArchiveSample.archive()))

        #expect(archive.html.contains("Order 1234"))
        #expect(archive.pageURL == WebArchiveSample.page)
        #expect(archive.pictures.map(\.contentID) == ["https://shop.example/img/logo.png", "https://shop.example/img/stamp.png"])
        #expect(archive.pictures.allSatisfy { $0.mimeType == "image/png" && $0.data == WebArchiveSample.pixel })
    }

    @Test func thePageIsReadInItsCharacterSet() throws {
        let latin = try #require("<p>Caf\u{E9}</p>".data(using: .isoLatin1))
        let archive = try #require(WebArchive.read(try WebArchiveSample.archive(html: latin, encoding: "ISO-8859-1")))

        #expect(archive.html.contains("Caf\u{E9}"))
    }

    @Test func otherDataIsNotAWebArchive() throws {
        #expect(WebArchive.read(Data("<html>not a plist</html>".utf8)) == nil)
        #expect(WebArchive.read(try WebArchiveSample.archive(mime: "text/plain")) == nil)
        let other = try PropertyListSerialization.data(fromPropertyList: ["a": 1], format: .binary, options: 0)
        #expect(WebArchive.read(other) == nil)
    }
}

@Suite struct WebArchiveInlineTests {
    @Test func savedPicturesBecomeDataAddresses() throws {
        let archive = try #require(WebArchive.read(try WebArchiveSample.archive()))
        let html = WebArchive.inlined(archive)
        let data = "data:image/png;base64,\(EmailSample.pixel)"

        #expect(html.components(separatedBy: data).count == 3)
        #expect(!html.contains("img/logo.png"))
        #expect(!html.contains("img/stamp.png"))
        #expect(html.contains("https://tracker.example/open.gif"))
        #expect(html.contains("Total $12"))
    }

    @Test func aPageWithNoAddressStillResolvesFullAddresses() {
        let picture = InlinePicture(contentID: "https://a.example/p.png", mimeType: "image/png", data: WebArchiveSample.pixel)
        let archive = WebArchive(
            html: "<p>Hi</p><img src=\"https://a.example/p.png\"><img src=\"p.png\">", pageURL: nil, pictures: [picture])
        let html = WebArchive.inlined(archive)

        #expect(html.contains("data:image/png;base64,"))
        #expect(html.contains("src=\"p.png\""))
        #expect(html.contains("Hi"))
    }
}
