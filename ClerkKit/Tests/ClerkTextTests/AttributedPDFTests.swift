// needs: swift
// run: swift test --package-path ClerkKit --filter AttributedPDFTests
//
// CLERK-015-T04. Covers CLERK-015-R05, R06. Protected: the developer does not change this file.

import AppKit
import ClerkText
import Foundation
import PDFKit
import Testing

@MainActor
@Suite struct AttributedPDFTests {
    static let paper = CGSize(width: 612, height: 792)

    @Test func longTextFillsMorePagesOfThePaperSize() throws {
        let lines = (1...200).map { "Line \($0) of the letter." }.joined(separator: "\n")
        let text = NSAttributedString(string: lines, attributes: [.font: NSFont.systemFont(ofSize: 12)])

        let data = try #require(AttributedPDF.render(text, paper: Self.paper))
        let document = try #require(PDFDocument(data: data))

        #expect(document.pageCount > 2)
        #expect(document.page(at: 0)?.bounds(for: .mediaBox).size == Self.paper)
        #expect(document.page(at: 0)?.string?.contains("Line 1 of the letter.") == true)
        let last = document.page(at: document.pageCount - 1)?.string ?? ""
        #expect(last.contains("Line 200 of the letter."))
        // The text keeps the margins: nothing starts in the left inch.
        let firstPage = try #require(document.page(at: 0))
        let selection = try #require(firstPage.selection(for: CGRect(origin: .zero, size: Self.paper)))
        let first = selection.bounds(for: firstPage)
        #expect(first.minX >= 71)
        #expect(first.maxY <= 792 - 71)
    }

    @Test func aPictureInTheTextIsDrawn() throws {
        // A bitmap picture, as in a document or an email; a picture drawn by code may be drawn as shapes.
        let pixels = try #require(Data(base64Encoded: EmailSample.pixel))
        let image = try #require(NSImage(data: pixels))
        image.size = CGSize(width: 40, height: 40)
        let attachment = NSTextAttachment()
        attachment.image = image
        let text = NSMutableAttributedString(string: "Logo: ")
        text.append(NSAttributedString(attachment: attachment))

        let data = try #require(AttributedPDF.render(text, paper: Self.paper))

        #expect(data.range(of: Data("/Image".utf8)) != nil)
    }

    @Test func emptyTextGivesOneEmptyPage() throws {
        let data = try #require(AttributedPDF.render(NSAttributedString(string: ""), paper: Self.paper))
        #expect(PDFDocument(data: data)?.pageCount == 1)
    }
}
