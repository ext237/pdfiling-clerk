// needs: swift
// run: swift test --package-path ClerkKit --filter PDFTagWriterTests
//
// Acceptance tests of CLERK-005-T05. Protected: the developer does not change this file.
// Covers CLERK-005-R11, R12, R13, R14, R15.

import ClerkEngine
import ClerkIndex
import CoreGraphics
import Foundation
import PDFKit
import Testing

@Suite struct PDFTagWriterTests {

    private static let appData = ClerkAppData(
        originalFingerprint: "abc", originalByteSize: 42,
        filingData: FilingData(originalFilename: "scan.pdf", entity: "Citizens Bank", category: "Banks"))

    @Test func keywordsMergeWithNoDuplicateIgnoringCase() {
        #expect(PDFTagWriter.merge(existing: ["bank", "2021"], tags: ["Bank", "statement"]) == ["bank", "2021", "statement"])
        #expect(PDFTagWriter.merge(existing: [], tags: ["a", "A", " ", "b"]) == ["a", "b"])
        #expect(PDFTagWriter.merge(existing: ["x"], tags: []) == ["x"])
    }

    @Test func aPlainPdfGetsItsKeywordsAndAppData() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent(".clerk-staging-1.pdf")
        try EngineTestPdf.write(to: url, pages: 3)
        let document = try #require(PDFDocument(url: url))
        var attributes = document.documentAttributes ?? [:]
        attributes[PDFDocumentAttribute.keywordsAttribute] = "bank; 2021"
        document.documentAttributes = attributes
        #expect(document.write(to: url))

        #expect(PDFTagWriter.write(tags: ["Bank", "statement"], appData: Self.appData, to: url))

        let facts = PDFFacts.read(url)
        #expect(facts.pageCount == 3)
        #expect(facts.keywords == ["bank", "2021", "statement"])
        #expect(facts.appData == Self.appData)
        // Each keyword is its own item, so Spotlight finds each one.
        let written = PDFDocument(url: url)?.documentAttributes?[PDFDocumentAttribute.keywordsAttribute] as? [String]
        #expect(written == ["bank", "2021", "statement"])
        let left = try FileManager.default.contentsOfDirectory(atPath: folder.url.path)
        #expect(left == [".clerk-staging-1.pdf"])
    }

    @Test func anEncryptedPdfIsNotChanged() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent("locked.pdf")
        var box = CGRect(x: 0, y: 0, width: 200, height: 200)
        let info = [kCGPDFContextOwnerPassword as String: "owner", kCGPDFContextAllowsCopying as String: false] as CFDictionary
        let context = try #require(CGContext(url as CFURL, mediaBox: &box, info))
        context.beginPDFPage(nil)
        context.endPDFPage()
        context.closePDF()
        let before = try Data(contentsOf: url)
        let document = try #require(PDFDocument(url: url))

        #expect(PDFTagWriter.isProtected(document))
        #expect(!PDFTagWriter.write(tags: ["a"], appData: Self.appData, to: url))
        #expect(try Data(contentsOf: url) == before)
    }

    @Test func aFileThatIsNotAPdfIsNotChanged() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent("bad.pdf")
        try Data("not a pdf".utf8).write(to: url)

        #expect(!PDFTagWriter.write(tags: ["a"], appData: Self.appData, to: url))
        #expect(try Data(contentsOf: url) == Data("not a pdf".utf8))
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.url.path) == ["bad.pdf"])
    }

    @Test func aPlainPdfIsNotProtected() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent("a.pdf")
        try EngineTestPdf.write(to: url, pages: 1)

        #expect(!PDFTagWriter.isProtected(try #require(PDFDocument(url: url))))
    }
}
