// needs: swift
// run: swift test --package-path ClerkKit --filter ScannedPageCheckTests
//
// Acceptance tests of CLERK-014-T03. Protected: the developer does not change this file.
// Covers CLERK-014-R03 and the resolution and colour of R04.

import ClerkText
import CoreGraphics
import Foundation
import PDFKit
import Testing

@Suite struct ScannedPageCheckTests {

    private static func firstPage(_ write: (URL) throws -> Void) throws -> PDFPage {
        let url = ScanSample.temporaryURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try write(url)
        let document = try #require(PDFDocument(url: url))
        return try #require(document.page(at: 0))
    }

    @Test func aColourScanGivesItsResolutionAndColour() throws {
        let page = try Self.firstPage { try ScanSample.writeScan(to: $0, dpi: 300, color: true) }
        let facts = try #require(ScannedPageCheck.facts(of: page))
        #expect(abs(facts.imageDPI - 300) < 2)
        #expect(facts.hasColor)
    }

    @Test func aBlackAndWhiteScanHasNoColour() throws {
        let page = try Self.firstPage { try ScanSample.writeScan(to: $0, dpi: 150, color: false) }
        let facts = try #require(ScannedPageCheck.facts(of: page))
        #expect(abs(facts.imageDPI - 150) < 2)
        #expect(!facts.hasColor)
    }

    @Test func aScanWithATextLayerIsAScanWithText() throws {
        let page = try Self.firstPage { try ScanSample.writeScan(to: $0, textLayer: "Scanner layer words") }
        let facts = try #require(ScannedPageCheck.facts(of: page))
        #expect(facts.hasText)
        #expect(abs(facts.imageDPI - 300) < 2)
    }

    @Test func aPageWithTextIsNotAScan() throws {
        let page = try Self.firstPage { try ScanSample.writeText(to: $0) }
        #expect(ScannedPageCheck.facts(of: page) == nil)
    }

    @Test func anImageThatCoversHalfThePageIsNotAScan() throws {
        let half = CGRect(x: 0, y: 0, width: 612, height: 396)
        let page = try Self.firstPage { try ScanSample.writeScan(to: $0, imageRect: half) }
        #expect(ScannedPageCheck.facts(of: page) == nil)
    }

    @Test func anEmptyPageIsNotAScan() throws {
        let page = try Self.firstPage { url in
            var box = ScanSample.page
            let pdf = try #require(CGContext(url as CFURL, mediaBox: &box, nil))
            pdf.beginPDFPage(nil)
            pdf.endPDFPage()
            pdf.closePDF()
        }
        #expect(ScannedPageCheck.facts(of: page) == nil)
    }
}
