// needs: swift
// run: swift test --package-path ClerkKit --filter TextExtractorTests
//
// Acceptance tests of CLERK-002-T01. Protected: the developer does not change this file.
// Covers CLERK-002-R01, CLERK-002-R02, CLERK-002-R11, CLERK-002-R19, CLERK-002-R20.
// Automates part of CLERK-002-Q01, CLERK-002-Q07, and CLERK-002-S01.
// The test PDFs are made at run time in a new temporary folder for each test.

import ClerkText
import CoreGraphics
import CoreText
import Foundation
import Testing

@Suite struct TextExtractorTests {

    // Text PDFs give the text of each page, in page order.
    @Test func textPdfGivesEmbeddedTextOfEachPage() throws {
        let folder = try TestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent("text.pdf")
        try TestPdf.write(to: url, pages: ["Alpha invoice 2026", "", "Gamma statement"])

        let result = TextExtractor().extract(fileAt: url)
        guard case .pages(let pages) = result else {
            Issue.record("Expected pages, got \(result)")
            return
        }
        #expect(pages.map(\.pageNumber) == [1, 2, 3])
        try #require(pages.count == 3)
        #expect(pages.map(\.textSource) == [.embedded, TextSource.none, .embedded])
        #expect(pages[0].text?.contains("Alpha invoice 2026") == true)
        #expect(pages[1].text == nil)
        #expect(pages[2].text?.contains("Gamma statement") == true)

        // The same file gives the same result each time. CLERK-002-R11.
        #expect(TextExtractor().extract(fileAt: url) == result)
    }

    // A damaged, empty, or missing file is unreadable.
    @Test func damagedFilesAreUnreadable() throws {
        let folder = try TestFolder()
        defer { folder.remove() }
        let notPdf = folder.url.appendingPathComponent("damaged.pdf")
        try Data("This is not a PDF file.".utf8).write(to: notPdf)
        let empty = folder.url.appendingPathComponent("empty.pdf")
        try Data().write(to: empty)
        let missing = folder.url.appendingPathComponent("missing.pdf")

        #expect(TextExtractor().extract(fileAt: notPdf) == .unreadable)
        #expect(TextExtractor().extract(fileAt: empty) == .unreadable)
        #expect(TextExtractor().extract(fileAt: missing) == .unreadable)
    }

    // A PDF that needs a password to open is password-protected. A PDF that only limits printing is not.
    @Test func lockedPdfIsPasswordProtected() throws {
        let folder = try TestFolder()
        defer { folder.remove() }
        let locked = folder.url.appendingPathComponent("locked.pdf")
        let ownerPassword = "owner-" + "pw-1"
        try TestPdf.write(
            to: locked, pages: ["Secret page"],
            userPassword: "user-" + "pw-1", ownerPassword: ownerPassword)
        let noPrint = folder.url.appendingPathComponent("no-print.pdf")
        try TestPdf.write(
            to: noPrint, pages: ["Printing blocked"],
            ownerPassword: ownerPassword, allowsPrinting: false)

        #expect(TextExtractor().extract(fileAt: locked) == .passwordProtected)
        let result = TextExtractor().extract(fileAt: noPrint)
        guard case .pages(let pages) = result else {
            Issue.record("Expected pages, got \(result)")
            return
        }
        #expect(pages.count == 1)
        #expect(pages.first?.textSource == .embedded)
        #expect(pages.first?.text?.contains("Printing blocked") == true)
    }

    // Each page of each PDF gives one entry, in order. Damaged bytes never stop the extractor.
    @Test func eachPdfGivesOneEntryPerPageAndBadBytesNeverCrash() throws {
        let folder = try TestFolder()
        defer { folder.remove() }
        var generator = PdfTestGenerator(seed: 0xC1E7_2001)

        // Part 1: 40 text PDFs with 1 to 12 pages. About one page in four is empty.
        for index in 0..<40 {
            let count = Int.random(in: 1...12, using: &generator)
            let texts = (1...count).map { page in
                Int.random(in: 0..<4, using: &generator) == 0 ? "" : "Marker \(index) page \(page)"
            }
            let url = folder.url.appendingPathComponent("gen-\(index).pdf")
            try TestPdf.write(to: url, pages: texts)
            let result = TextExtractor().extract(fileAt: url)
            guard case .pages(let pages) = result else {
                Issue.record("PDF \(index): expected pages, got \(result)")
                continue
            }
            #expect(pages.map(\.pageNumber) == Array(1...count))
            for (page, text) in zip(pages, texts) {
                if text.isEmpty {
                    #expect(page.textSource == TextSource.none && page.text == nil)
                } else {
                    #expect(page.textSource == .embedded && page.text?.contains(text) == true)
                }
            }
        }

        // Part 2: 200 damaged files: cut, changed, or random bytes. The result is unreadable or pages.
        let goodUrl = folder.url.appendingPathComponent("good.pdf")
        try TestPdf.write(to: goodUrl, pages: ["Good one", "Good two"])
        let good = try Data(contentsOf: goodUrl)
        for index in 0..<200 {
            let bytes = PdfTestGenerator.damage(good, kind: index % 3, using: &generator)
            let url = folder.url.appendingPathComponent("bad-\(index).pdf")
            try bytes.write(to: url)
            let result = TextExtractor().extract(fileAt: url)
            if case .passwordProtected = result {
                Issue.record("Damaged file \(index) reported password_protected")
            }
            if case .pages(let pages) = result {
                #expect(!pages.isEmpty)
                #expect(pages.map(\.pageNumber) == Array(1...max(pages.count, 1)))
            }
        }
    }
}

/// A new temporary folder for one test.
struct TestFolder {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClerkTextTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    func remove() {
        // A folder left in the temporary directory does not change a test result.
        try? FileManager.default.removeItem(at: url)
    }
}

/// Writes test PDFs with Core Graphics. Each string is the text of one page. An empty string gives an empty page.
enum TestPdf {
    enum WriteError: Error {
        case noContext
    }

    static func write(
        to url: URL, pages: [String], userPassword: String? = nil,
        ownerPassword: String? = nil, allowsPrinting: Bool = true
    ) throws {
        var mediaBox = CGRect(x: 0, y: 0, width: 612, height: 792)
        var info: [CFString: Any] = [kCGPDFContextAllowsPrinting: allowsPrinting]
        if let userPassword {
            info[kCGPDFContextUserPassword] = userPassword
        }
        if let ownerPassword {
            info[kCGPDFContextOwnerPassword] = ownerPassword
        }
        guard let context = CGContext(url as CFURL, mediaBox: &mediaBox, info as CFDictionary) else {
            throw WriteError.noContext
        }

        // Draw each page. Core Text writes a text layer that PDFKit can read.
        let font = CTFontCreateWithName("Helvetica" as CFString, 18, nil)
        for text in pages {
            context.beginPDFPage(nil)
            if !text.isEmpty {
                let attributed = NSAttributedString(
                    string: text, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font])
                let line = CTLineCreateWithAttributedString(attributed)
                context.textPosition = CGPoint(x: 72, y: 700)
                CTLineDraw(line, context)
            }
            context.endPDFPage()
        }
        context.closePDF()
    }
}

/// SplitMix64 with a fixed seed, so each run uses the same inputs. It also damages PDF bytes.
struct PdfTestGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }

    /// Kind 0 cuts the file. Kind 1 changes 1 to 20 bytes. Kind 2 gives 0 to 4,096 random bytes.
    static func damage(_ data: Data, kind: Int, using generator: inout PdfTestGenerator) -> Data {
        var bytes = [UInt8](data)
        switch kind {
        case 0:
            return Data(bytes.prefix(Int.random(in: 0..<bytes.count, using: &generator)))
        case 1:
            for _ in 0..<Int.random(in: 1...20, using: &generator) {
                bytes[Int.random(in: 0..<bytes.count, using: &generator)] = UInt8.random(in: 0...255, using: &generator)
            }
            return Data(bytes)
        default:
            return Data((0..<Int.random(in: 0...4_096, using: &generator)).map { _ in
                UInt8.random(in: 0...255, using: &generator)
            })
        }
    }
}
