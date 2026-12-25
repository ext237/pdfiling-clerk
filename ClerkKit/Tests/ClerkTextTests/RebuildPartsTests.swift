// needs: swift
// run: swift test --package-path ClerkKit --filter RebuildPartsTests
//
// Acceptance tests of CLERK-014-T05-SUB1 and SUB2. Protected: the developer does not change this file.

import ClerkText
import CoreGraphics
import Foundation
import PDFKit
import Testing

@Suite struct RebuildPartsTests {

    private static func pageRef() throws -> CGPDFPage {
        let url = ScanSample.temporaryURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try ScanSample.writeScan(to: url, dpi: 100, color: true)
        let provider = try #require(CGDataProvider(data: try Data(contentsOf: url) as CFData))
        return try #require(CGPDFDocument(provider)?.page(at: 1))
    }

    private static func pdfSize(_ image: CGImage) throws -> Int {
        let data = NSMutableData()
        let consumer = try #require(CGDataConsumer(data: data as CFMutableData))
        var box = ScanSample.page
        let context = try #require(CGContext(consumer: consumer, mediaBox: &box, nil))
        context.beginPDFPage(nil)
        context.draw(image, in: box)
        context.endPDFPage()
        context.closePDF()
        return data.length
    }

    @Test func thePageImageHasTheSizeOfItsDpi() throws {
        let colour = try #require(RebuildParts.pageImage(try Self.pageRef(), box: ScanSample.page, dpi: 150, gray: false))
        #expect(colour.width == 1275 && colour.height == 1650)
        #expect(colour.colorSpace?.numberOfComponents == 3)
        let gray = try #require(RebuildParts.pageImage(try Self.pageRef(), box: ScanSample.page, dpi: 72, gray: true))
        #expect(gray.width == 612 && gray.height == 792)
        #expect(gray.colorSpace?.numberOfComponents == 1)
    }

    @Test func aJpegKeepsTheSizeAndShrinksWithQuality() throws {
        let image = try #require(RebuildParts.pageImage(try Self.pageRef(), box: ScanSample.page, dpi: 150, gray: false))
        let high = try #require(RebuildParts.jpeg(image, quality: 0.9))
        let low = try #require(RebuildParts.jpeg(image, quality: 0.3))
        #expect(high.width == 1275 && high.height == 1650)
        // A PDF keeps a JPEG image as JPEG bytes, so its size shows the size of the JPEG.
        let highSize = try Self.pdfSize(high)
        let lowSize = try Self.pdfSize(low)
        #expect(lowSize < highSize)
        #expect(highSize < 1275 * 1650 * 3 / 4)
    }

    @Test func invisibleLinesAreTextAtTheirPlace() throws {
        let data = NSMutableData()
        let consumer = try #require(CGDataConsumer(data: data as CFMutableData))
        var box = ScanSample.page
        let context = try #require(CGContext(consumer: consumer, mediaBox: &box, nil))
        context.beginPDFPage(nil)
        RebuildParts.drawInvisible([
            RecognizedLine(text: "Citizens Bank", box: CGRect(x: 0.12, y: 0.89, width: 0.3, height: 0.025)),
            RecognizedLine(text: "Statement", box: CGRect(x: 0.5, y: 0.1, width: 0.2, height: 0.025)),
        ], in: box, context: context)
        context.endPDFPage()
        context.closePDF()

        let page = try #require(PDFDocument(data: data as Data)?.page(at: 0))
        let text = try #require(page.string)
        #expect(text.contains("Citizens Bank"))
        #expect(text.contains("Statement"))
        let first = try #require(page.selection(for: NSRange(location: 0, length: 8))).bounds(for: page)
        #expect(abs(first.minX - 612 * 0.12) < 10)
        #expect(first.minY > 792 * 0.86 && first.minY < 792 * 0.92)
        // The text is as wide as its place.
        let whole = try #require(page.selection(for: NSRange(location: 0, length: 13))).bounds(for: page)
        #expect(abs(whole.width - 612 * 0.3) < 15)
    }
}
