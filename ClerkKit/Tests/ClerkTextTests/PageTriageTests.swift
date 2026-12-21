// needs: swift
// run: swift test --package-path ClerkKit --filter PageTriageTests
//
// Acceptance tests of CLERK-002-T02. Protected: the developer does not change this file.
// Covers CLERK-002-R03, CLERK-002-R06, CLERK-002-R07, CLERK-002-R22, CLERK-002-R23.
// Automates CLERK-002-Q01 (one PDF), CLERK-002-Q02, CLERK-002-Q03 (small limits), and CLERK-002-Q07 step 2.
// The test PDFs are made at run time in a new temporary folder for each test.
// Test 1 uses Vision OCR on the Mac. Tests 2, 3, and 4 use a fake recognizer.

import ClerkText
import CoreGraphics
import CoreText
import Foundation
import Testing

@Suite struct PageTriageTests {

    // A text page keeps its text, a white page is blank, and a scanned page gets Vision OCR text.
    @Test func textBlankAndScannedPagesGetTheirSource() async throws {
        let folder = try TestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent("mixed.pdf")
        try TriagePdf.write(
            to: url,
            pages: [
                TriagePage(text: "Total due 2026"),
                TriagePage(),
                TriagePage(scannedText: "INVOICE 2026"),
            ])

        let result = await PageTriage().triage(fileAt: url, ocrPageLimit: 25)

        guard case .pages(let pages) = result else {
            Issue.record("Expected pages, got \(result)")
            return
        }
        #expect(pages.map(\.pageNumber) == [1, 2, 3])
        #expect(pages.map(\.textSource) == [.embedded, .blank, .ocr])
        #expect(pages[0].text?.contains("Total due 2026") == true)
        #expect(pages[1].text == nil)
        #expect(pages[2].text?.uppercased().contains("INVOICE") == true)
    }

    // A page with a broken text layer gets OCR. A short, normal line keeps its embedded text.
    @Test func brokenTextLayerGetsOcrAndShortTextDoesNot() async throws {
        let folder = try TestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent("broken.pdf")
        try TriagePdf.write(
            to: url,
            pages: [
                TriagePage(
                    text: "\u{25A0}\u{25C6}\u{25CF}\u{25B2}\u{25A0}\u{25C6}\u{25CF}\u{25B2}\u{25A0}\u{25C6}",
                    scannedText: "WATER BILL"),
                TriagePage(text: "Hi"),
            ])
        let recognizer = FakeRecognizer(texts: ["OCR TEXT"])

        let result = await PageTriage(recognizer: recognizer).triage(fileAt: url, ocrPageLimit: 25)

        #expect(
            result
                == .pages([
                    PageText(pageNumber: 1, text: "OCR TEXT", textSource: .ocr),
                    PageText(pageNumber: 2, text: "Hi", textSource: .embedded),
                ]))
        #expect(recognizer.calls == 1)
    }

    // The triage counts each page that needs OCR before the first OCR call, and runs no OCR above the limit.
    // OCR never runs on the main thread, and each image has 3,000 pixels or fewer on its longer side.
    @MainActor
    @Test func ocrLimitIsCheckedBeforeAnyOcr() async throws {
        let folder = try TestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent("scan.pdf")
        try TriagePdf.write(
            to: url,
            pages: [
                TriagePage(scannedText: "PAGE ONE"),
                TriagePage(text: "Statement"),
                TriagePage(scannedText: "PAGE THREE"),
                TriagePage(scannedText: "PAGE FOUR", size: CGSize(width: 4000, height: 2000)),
            ])

        let refused = FakeRecognizer(texts: ["A", "B", "C"])
        let refusedResult = await PageTriage(recognizer: refused).triage(fileAt: url, ocrPageLimit: 2)
        #expect(refusedResult == .tooManyOcrPages)
        #expect(refused.calls == 0)

        let accepted = FakeRecognizer(texts: ["A", "B", "C"])
        let acceptedResult = await PageTriage(recognizer: accepted).triage(fileAt: url, ocrPageLimit: 3)
        #expect(
            acceptedResult
                == .pages([
                    PageText(pageNumber: 1, text: "A", textSource: .ocr),
                    PageText(pageNumber: 2, text: "Statement", textSource: .embedded),
                    PageText(pageNumber: 3, text: "B", textSource: .ocr),
                    PageText(pageNumber: 4, text: "C", textSource: .ocr),
                ]))
        #expect(accepted.calls == 3)
        #expect(accepted.callsOnMainThread == 0)
        #expect(accepted.largestImageSide <= 3000)
        #expect(accepted.largestImageSide >= 1000)
    }

    // A PDF with no page text after OCR is unreadable. A failed OCR page has no text. A damaged file gets no OCR.
    @Test func noTextAfterOcrIsUnreadable() async throws {
        let folder = try TestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent("scan.pdf")
        try TriagePdf.write(
            to: url,
            pages: [TriagePage(scannedText: "PAGE ONE"), TriagePage(scannedText: "PAGE TWO")])

        let failing = FakeRecognizer(texts: [nil, nil])
        #expect(await PageTriage(recognizer: failing).triage(fileAt: url, ocrPageLimit: 25) == .unreadable)

        let empty = FakeRecognizer(texts: ["  \n", ""])
        #expect(await PageTriage(recognizer: empty).triage(fileAt: url, ocrPageLimit: 25) == .unreadable)

        let partial = FakeRecognizer(texts: [nil, "OK"])
        #expect(
            await PageTriage(recognizer: partial).triage(fileAt: url, ocrPageLimit: 25)
                == .pages([
                    PageText(pageNumber: 1, text: nil, textSource: .none),
                    PageText(pageNumber: 2, text: "OK", textSource: .ocr),
                ]))

        let notPdf = folder.url.appendingPathComponent("damaged.pdf")
        try Data("This is not a PDF file.".utf8).write(to: notPdf)
        let unused = FakeRecognizer(texts: ["X"])
        #expect(await PageTriage(recognizer: unused).triage(fileAt: notPdf, ocrPageLimit: 25) == .unreadable)
        #expect(unused.calls == 0)
    }
}

/// A recognizer that returns the next text of its list for each call. A nil text throws.
final class FakeRecognizer: PageTextRecognizer, @unchecked Sendable {
    struct Failure: Error {}

    private let lock = NSLock()
    private var texts: [String?]
    private(set) var calls = 0
    private(set) var callsOnMainThread = 0
    private(set) var largestImageSide = 0

    init(texts: [String?]) {
        self.texts = texts
    }

    func recognizeText(in image: CGImage) throws -> String {
        lock.lock()
        defer { lock.unlock() }
        calls += 1
        if Thread.isMainThread {
            callsOnMainThread += 1
        }
        largestImageSide = max(largestImageSide, image.width, image.height)
        guard !texts.isEmpty, let text = texts.removeFirst() else {
            throw Failure()
        }
        return text
    }
}

/// The content of one test page. `text` is a text layer. `scannedText` is an image of text, with no text layer.
struct TriagePage {
    var text: String = ""
    var scannedText: String = ""
    var size = CGSize(width: 612, height: 792)
}

/// Writes test PDFs with Core Graphics, one `TriagePage` for each page.
enum TriagePdf {
    enum WriteError: Error {
        case noContext
        case noImage
    }

    static func write(to url: URL, pages: [TriagePage]) throws {
        guard let context = CGContext(url as CFURL, mediaBox: nil, nil) else {
            throw WriteError.noContext
        }

        // Draw the scanned image, then the text layer, of each page.
        for page in pages {
            var box = CGRect(origin: .zero, size: page.size)
            let info = [kCGPDFContextMediaBox as String: Data(bytes: &box, count: MemoryLayout<CGRect>.size)]
            context.beginPDFPage(info as CFDictionary)
            if !page.scannedText.isEmpty {
                let image = try scannedImage(page.scannedText)
                context.draw(image, in: CGRect(x: 36, y: page.size.height - 300, width: 540, height: 180))
            }
            if !page.text.isEmpty {
                draw(page.text, size: 18, at: CGPoint(x: 72, y: page.size.height - 92), in: context)
            }
            context.endPDFPage()
        }
        context.closePDF()
    }

    /// Makes a white bitmap with black text, like a scanned page.
    private static func scannedImage(_ text: String) throws -> CGImage {
        guard
            let bitmap = CGContext(
                data: nil, width: 1500, height: 500, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        else {
            throw WriteError.noContext
        }
        bitmap.setFillColor(gray: 1, alpha: 1)
        bitmap.fill(CGRect(x: 0, y: 0, width: 1500, height: 500))
        bitmap.setFillColor(gray: 0, alpha: 1)
        draw(text, size: 120, at: CGPoint(x: 60, y: 190), in: bitmap)
        guard let image = bitmap.makeImage() else {
            throw WriteError.noImage
        }
        return image
    }

    private static func draw(_ text: String, size: CGFloat, at point: CGPoint, in context: CGContext) {
        let font = CTFontCreateWithName("Helvetica" as CFString, size, nil)
        let attributed = NSAttributedString(
            string: text,
            attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font])
        let line = CTLineCreateWithAttributedString(attributed)
        context.textPosition = point
        CTLineDraw(line, context)
    }
}
