// needs: swift
// run: swift test --package-path ClerkKit --filter DocumentTextTests
//
// CLERK-015-T05. Covers CLERK-015-R05, R07. Protected: the developer does not change this file.

import AppKit
import ClerkText
import Foundation
import Testing

@MainActor
@Suite struct DocumentTextTests {
    private static func write(
        _ text: String, as type: NSAttributedString.DocumentType, to url: URL, bold: Bool = false
    ) throws {
        let font = bold ? NSFont.boldSystemFont(ofSize: 14) : NSFont.systemFont(ofSize: 14)
        let styled = NSAttributedString(string: text, attributes: [.font: font])
        let data = try styled.data(
            from: NSRange(location: 0, length: styled.length), documentAttributes: [.documentType: type])
        try data.write(to: url)
    }

    private static func attachments(_ text: NSAttributedString) -> Int {
        var count = 0
        text.enumerateAttribute(.attachment, in: NSRange(location: 0, length: text.length)) { value, _, _ in
            if value != nil { count += 1 }
        }
        return count
    }

    @Test func plainTextIsReadInUtf8OrLatin1() throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let utf8 = folder.appendingPathComponent("menu.TXT")
        try Data("Café menu\nSoup".utf8).write(to: utf8)
        let latin = folder.appendingPathComponent("old.txt")
        try Data([0x43, 0x61, 0x66, 0xE9, 0x20, 0x62, 0x69, 0x6C, 0x6C]).write(to: latin)

        #expect(DocumentText.read(utf8)?.string == "Café menu\nSoup")
        #expect(DocumentText.read(latin)?.string.contains("Caf") == true)
        #expect(DocumentText.read(latin)?.string.contains("bill") == true)
    }

    @Test func wordRtfAndOpenDocumentKeepTheirText() throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let files: [(String, NSAttributedString.DocumentType)] = [
            ("letter.docx", .officeOpenXML), ("letter.doc", .docFormat), ("letter.rtf", .rtf), ("letter.odt", .openDocument),
        ]
        for (name, type) in files {
            let url = folder.appendingPathComponent(name)
            try Self.write("Dear customer, your bill is ready.", as: type, to: url, bold: true)

            let read = try #require(DocumentText.read(url), "\(name) was not read")
            #expect(read.string.contains("Dear customer, your bill is ready."), "\(name)")
        }
        // Styles are kept: the RTF text is bold.
        let rtf = try #require(DocumentText.read(folder.appendingPathComponent("letter.rtf")))
        let font = rtf.attribute(.font, at: 0, effectiveRange: nil) as? NSFont
        #expect(font?.fontDescriptor.symbolicTraits.contains(.bold) == true)
    }

    @Test func htmlIsCleanedBeforeItIsRead() throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("page.html")
        let html = "<html><body><h1>Receipt</h1><script>document.write('Injected')</script>"
            + "<img src=\"https://x.example/pixel.gif\"><p>Total 12</p></body></html>"
        try Data(html.utf8).write(to: url)

        let read = try #require(DocumentText.read(url))

        #expect(read.string.contains("Receipt"))
        #expect(read.string.contains("Total 12"))
        #expect(!read.string.contains("Injected"))
        #expect(Self.attachments(read) == 0)
    }

    @Test func otherFilesGiveNil() throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let pages = folder.appendingPathComponent("plan.pages")
        try Data("x".utf8).write(to: pages)

        #expect(DocumentText.read(pages) == nil)
        #expect(DocumentText.read(folder.appendingPathComponent("missing.docx")) == nil)
    }
}
