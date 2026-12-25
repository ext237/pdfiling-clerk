// needs: swift
// run: swift test --package-path ClerkKit --filter ScannedPageRebuildTests
//
// Acceptance tests of CLERK-014-T05. Protected: the developer does not change this file.
// Covers CLERK-014-R04 and R05.

import ClerkModel
import ClerkText
import CoreGraphics
import Foundation
import PDFKit
import Testing

/// A recognizer that gives fixed lines.
struct FixedLines: PageLineRecognizer {
    let lines: [RecognizedLine]
    func recognizeLines(in image: CGImage) throws -> [RecognizedLine] { lines }
}

@Suite struct ScannedPageRebuildTests {

    private static let lines = [
        RecognizedLine(text: "Citizens Bank", box: CGRect(x: 0.12, y: 0.89, width: 0.3, height: 0.025)),
        RecognizedLine(text: "Statement of account", box: CGRect(x: 0.12, y: 0.84, width: 0.45, height: 0.025)),
    ]

    private struct Scan {
        let document: PDFDocument
        let page: PDFPage
        let size: Int
    }

    private static func scan(color: Bool = true, dpi: Double = 300) throws -> Scan {
        let url = ScanSample.temporaryURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try ScanSample.writeScan(to: url, dpi: dpi, color: color)
        let size = try #require(try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int)
        let document = try #require(PDFDocument(url: url))
        return Scan(document: document, page: try #require(document.page(at: 0)), size: size)
    }

    private static func rebuilt(_ scan: Scan, _ options: RebuildOptions, hasColor: Bool = true) throws -> PDFPage {
        let facts = ScannedPageFacts(imageDPI: 300, hasColor: hasColor)
        let data = try #require(ScannedPageRebuild.rebuild(
            scan.page, facts: facts, options: options, recognizer: FixedLines(lines: lines)))
        let document = try #require(PDFDocument(data: data))
        #expect(document.pageCount == 1)
        return try #require(document.page(at: 0))
    }

    @Test func aCompressedPageIsSmallerAndKeepsItsSize() throws {
        let scan = try Self.scan()
        let options = RebuildOptions(compress: true, level: .balanced, grayscale: false, searchable: false)
        let facts = ScannedPageFacts(imageDPI: 300, hasColor: true)

        let data = try #require(ScannedPageRebuild.rebuild(
            scan.page, facts: facts, options: options, recognizer: FixedLines(lines: [])))

        #expect(data.count < scan.size)
        let page = try #require(PDFDocument(data: data)?.page(at: 0))
        #expect(page.bounds(for: .mediaBox) == scan.page.bounds(for: .mediaBox))
        let newFacts = try #require(ScannedPageCheck.facts(of: page))
        #expect(abs(newFacts.imageDPI - 200) < 2)
        #expect(newFacts.hasColor)
    }

    @Test func eachLevelHasItsResolution() throws {
        let scan = try Self.scan()
        for level in ImageLevel.allCases {
            let page = try Self.rebuilt(scan, RebuildOptions(compress: true, level: level, grayscale: false, searchable: false))
            let facts = try #require(ScannedPageCheck.facts(of: page))
            #expect(abs(facts.imageDPI - level.dpi) < 2, "\(level)")
        }
    }

    @Test func grayscaleRemovesTheColour() throws {
        let scan = try Self.scan()
        let asked = try Self.rebuilt(scan, RebuildOptions(compress: true, level: .balanced, grayscale: true, searchable: false))
        #expect(ScannedPageCheck.facts(of: asked)?.hasColor == false)
        // A page with no colour becomes grayscale without being asked.
        let plain = try Self.scan(color: false)
        let page = try Self.rebuilt(
            plain, RebuildOptions(compress: true, level: .balanced, grayscale: false, searchable: false), hasColor: false)
        #expect(ScannedPageCheck.facts(of: page)?.hasColor == false)
    }

    @Test func searchablePagesHaveTheLinesAsText() throws {
        let scan = try Self.scan()
        let page = try Self.rebuilt(scan, RebuildOptions(compress: true, level: .balanced, grayscale: false, searchable: true))
        let text = try #require(page.string)
        #expect(text.contains("Citizens Bank"))
        #expect(text.contains("Statement of account"))
        // The text is where the line was read: in the top part of the page.
        let selection = try #require(page.selection(for: NSRange(location: 0, length: 5)))
        let bounds = selection.bounds(for: page)
        #expect(bounds.minY > 792 * 0.8)
        #expect(bounds.minX > 612 * 0.08 && bounds.minX < 612 * 0.2)
    }

    @Test func searchableOnlyKeepsThePageImage() throws {
        let scan = try Self.scan()
        let page = try Self.rebuilt(scan, RebuildOptions(compress: false, level: .balanced, grayscale: false, searchable: true))
        #expect(page.string?.contains("Citizens Bank") == true)
        #expect(page.bounds(for: .mediaBox) == scan.page.bounds(for: .mediaBox))
    }

    @Test func aRotatedPageKeepsItsLook() throws {
        let scan = try Self.scan()
        scan.page.rotation = 90
        let page = try Self.rebuilt(scan, RebuildOptions(compress: true, level: .small, grayscale: false, searchable: false))
        let shown = page.bounds(for: .mediaBox).applying(CGAffineTransform(rotationAngle: CGFloat(page.rotation) * .pi / 180))
        #expect(abs(abs(shown.width) - 792) < 1)
        #expect(abs(abs(shown.height) - 612) < 1)
    }
}
