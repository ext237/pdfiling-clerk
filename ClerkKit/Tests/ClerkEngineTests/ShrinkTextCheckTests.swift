// needs: swift
// run: swift test --package-path ClerkKit --filter ShrinkTextCheckTests
//
// CLERK-014-T08. Covers CLERK-014-R09: a changed file keeps all the embedded text of each page.
// Protected: the developer does not change this file.

import ClerkEngine
import CoreGraphics
import CoreText
import Foundation
import PDFKit
import Testing

@Suite struct ShrinkTextCheckTests {
    struct WriteError: Error {}

    /// Writes a one-page PDF with `lines` of visible text.
    private static func write(_ lines: [String], to url: URL) throws {
        var box = CGRect(x: 0, y: 0, width: 612, height: 792)
        guard let pdf = CGContext(url as CFURL, mediaBox: &box, nil) else { throw WriteError() }
        let font = CTFontCreateWithName("Helvetica" as CFString, 14, nil)
        let attributes = [NSAttributedString.Key(kCTFontAttributeName as String): font]
        pdf.beginPDFPage(nil)
        for (index, line) in lines.enumerated() {
            pdf.textPosition = CGPoint(x: 72, y: 700 - 30 * Double(index))
            CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: line, attributes: attributes)), pdf)
        }
        pdf.endPDFPage()
        pdf.closePDF()
    }

    private static func passes(original: [String], changed: [String]) throws -> Bool {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let before = folder.url.appendingPathComponent("before.pdf")
        let after = folder.url.appendingPathComponent("after.pdf")
        try write(original, to: before)
        try write(changed, to: after)
        let document = try #require(PDFDocument(url: before))
        return PDFShrink.checks(after, pageCount: 1, texts: PDFShrink.pageTexts(document))
    }

    @Test func losingOneWordOfALongPageFails() throws {
        let line = "Citizens Bank monthly statement for the account ending in 4821, March 2021"
        #expect(try !Self.passes(original: [line, "Opening balance and closing balance"],
                                 changed: [line, "Opening balance and closing"]))
    }

    @Test func theSameTextWithOtherSpacesAndLinesPasses() throws {
        #expect(try Self.passes(original: ["Citizens     Bank      statement", "March    2021"],
                                changed: ["Citizens Bank", "statement March 2021"]))
    }

    @Test func moreTextPasses() throws {
        #expect(try Self.passes(original: ["Citizens Bank"], changed: ["Citizens Bank", "Statement"]))
    }
}
