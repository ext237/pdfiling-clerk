// needs: swift
// run: swift test --package-path ClerkKit --filter PixelLimitTests
//
// CLERK-015-T18. Covers CLERK-015-R04 and CLERK-014-R04: a picture or page is never drawn larger than the limit,
// so a small file cannot fill the memory. Protected: the developer does not change this file.

import ClerkText
import CoreGraphics
import Foundation
import ImageIO
import Testing

@Suite struct PixelLimitTests {

    private static func pageRef() throws -> CGPDFPage {
        let url = ScanSample.temporaryURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try ScanSample.writeScan(to: url, dpi: 100, color: true)
        let provider = try #require(CGDataProvider(data: try Data(contentsOf: url) as CFData))
        return try #require(CGPDFDocument(provider)?.page(at: 1))
    }

    @Test func aHugePageIsNotDrawn() throws {
        let page = try Self.pageRef()

        #expect(RebuildParts.pageImage(page, box: CGRect(x: 0, y: 0, width: 14_400, height: 14_400), dpi: 300, gray: true) == nil)
        #expect(RebuildParts.pageImage(page, box: ScanSample.page, dpi: 300, gray: true) != nil)
        #expect(RebuildParts.maxPixels == 200_000_000)
    }

    @Test func aPictureIsDrawnAtMostTheLongestSide() {
        #expect(ImagePDF.maxSide == 10_000)
        #expect(ImagePDF.drawnSide(width: 4000, height: 3000) == 4000)
        #expect(ImagePDF.drawnSide(width: 3000, height: 12_000) == 10_000)
        #expect(ImagePDF.drawnSide(width: 0, height: 0) == 0)
    }

    @Test func aVeryWidePictureStillBecomesAPdf() throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("wide.png")
        try ConvertSample.write([try ConvertSample.picture(width: 12_000, height: 40)], to: url, type: "public.png")

        #expect(ImagePDF.make(from: url, paper: CGSize(width: 612, height: 792)) != nil)
    }
}
