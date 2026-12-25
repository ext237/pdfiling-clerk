// needs: swift
// run: swift test --package-path ClerkKit --filter ImagePDFTests
//
// CLERK-015-T02. Covers CLERK-015-R04. Protected: the developer does not change this file.

import ClerkText
import CoreGraphics
import Foundation
import PDFKit
import Testing

@Suite struct ImagePDFTests {
    static let paper = CGSize(width: 612, height: 792)

    private static func pages(_ data: Data?) throws -> [CGRect] {
        let bytes = try #require(data)
        let document = try #require(PDFDocument(data: bytes))
        return (0..<document.pageCount).compactMap { document.page(at: $0)?.bounds(for: .mediaBox) }
    }

    @Test func aWideJpegBecomesOneWidePageThatFitsThePaper() throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("photo.JPG")
        try ConvertSample.write([try ConvertSample.picture(width: 1200, height: 800)], to: url, type: "public.jpeg")

        let data = ImagePDF.make(from: url, paper: Self.paper)
        let pages = try Self.pages(data)

        #expect(pages.count == 1)
        let page = try #require(pages.first)
        // The page has the picture's shape and fits inside the paper turned sideways (792 by 612).
        #expect(abs(page.width / page.height - 1.5) < 0.01)
        #expect(page.width <= 792.5 && page.height <= 612.5)
        #expect(abs(page.width - 792) < 0.5 || abs(page.height - 612) < 0.5)
        // An upright JPEG is put in as it is: the PDF holds JPEG data and is not much bigger than the file.
        let pdf = try #require(data)
        #expect(pdf.range(of: Data("/DCTDecode".utf8)) != nil)
        let values = try url.resourceValues(forKeys: [.fileSizeKey])
        let fileSize = try #require(values.fileSize)
        #expect(pdf.count < fileSize + 20_000)
    }

    @Test func aTurnedJpegIsPutUpright() throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("turned.jpg")
        // Orientation 6: the stored picture is wide, but it is shown turned a quarter, so it is tall.
        try ConvertSample.write(
            [try ConvertSample.picture(width: 1200, height: 800)], to: url, type: "public.jpeg", orientation: 6)

        let pages = try Self.pages(ImagePDF.make(from: url, paper: Self.paper))
        let page = try #require(pages.first)

        #expect(page.height > page.width)
        #expect(abs(page.height / page.width - 1.5) < 0.01)
    }

    @Test func aPngKeepsItsShapeAndIsStoredWithoutLoss() throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("screen.png")
        try ConvertSample.write([try ConvertSample.picture(width: 300, height: 300)], to: url, type: "public.png")

        let data = ImagePDF.make(from: url, paper: Self.paper)
        let pages = try Self.pages(data)
        let page = try #require(pages.first)

        #expect(abs(page.width - page.height) < 0.5)
        #expect(abs(page.width - 612) < 0.5)
        let pdf = try #require(data)
        #expect(pdf.range(of: Data("/DCTDecode".utf8)) == nil)
    }

    @Test func aTiffGivesOnePageForEachImage() throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("scan.tiff")
        let picture = try ConvertSample.picture(width: 400, height: 600)
        try ConvertSample.write([picture, picture], to: url, type: "public.tiff")

        #expect(try Self.pages(ImagePDF.make(from: url, paper: Self.paper)).count == 2)
    }

    @Test func aFileThatIsNoImageGivesNil() throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("fake.jpg")
        try Data("not a picture".utf8).write(to: url)

        #expect(ImagePDF.make(from: url, paper: Self.paper) == nil)
        #expect(ImagePDF.make(from: folder.appendingPathComponent("missing.png"), paper: Self.paper) == nil)
    }
}
