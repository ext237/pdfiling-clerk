// needs: swift
// run: swift test --package-path ClerkKit --filter ScannedPagePartsTests
//
// Acceptance tests of CLERK-014-T03-SUB1 and SUB2. Protected: the developer does not change this file.

import ClerkText
import CoreGraphics
import Foundation
import Testing

@Suite struct ScannedPagePartsTests {

    private static func pageRef(_ write: (URL) throws -> Void) throws -> CGPDFPage {
        let url = ScanSample.temporaryURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try write(url)
        let data = try Data(contentsOf: url)
        let provider = try #require(CGDataProvider(data: data as CFData))
        let document = try #require(CGPDFDocument(provider))
        return try #require(document.page(at: 1))
    }

    @Test func theImageSizeOfAScan() throws {
        let page = try Self.pageRef { try ScanSample.writeScan(to: $0, dpi: 300) }
        #expect(ScannedPageParts.imageSize(of: page) == CGSize(width: 2550, height: 3300))
        let small = try Self.pageRef { try ScanSample.writeScan(to: $0, dpi: 100) }
        #expect(ScannedPageParts.imageSize(of: small) == CGSize(width: 850, height: 1100))
    }

    @Test func aPageWithNoImageHasNoSize() throws {
        let page = try Self.pageRef { try ScanSample.writeText(to: $0) }
        #expect(ScannedPageParts.imageSize(of: page) == nil)
    }

    @Test func colourIsFound() throws {
        let colour = try Self.pageRef { try ScanSample.writeScan(to: $0, dpi: 100, color: true) }
        #expect(ScannedPageParts.hasColor(colour, box: ScanSample.page))
        let plain = try Self.pageRef { try ScanSample.writeScan(to: $0, dpi: 100, color: false) }
        #expect(!ScannedPageParts.hasColor(plain, box: ScanSample.page))
    }

    @Test func theCoverageIsWhereTheImageIsDrawn() throws {
        let whole = try Self.pageRef { try ScanSample.writeScan(to: $0, dpi: 72) }
        #expect(abs((ScannedPageParts.imageCoverage(of: whole, box: ScanSample.page) ?? 0) - 1) < 0.01)
        let half = try Self.pageRef { try ScanSample.writeScan(to: $0, dpi: 72, imageRect: CGRect(x: 0, y: 0, width: 612, height: 396)) }
        #expect(abs((ScannedPageParts.imageCoverage(of: half, box: ScanSample.page) ?? 0) - 0.5) < 0.01)
        let text = try Self.pageRef { try ScanSample.writeText(to: $0) }
        #expect(ScannedPageParts.imageCoverage(of: text, box: ScanSample.page) == nil)
    }
}
