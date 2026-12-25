// needs: swift
// run: swift test --package-path ClerkKit --filter PDFShrinkTests
//
// CLERK-014-T06 and T07: the shrink step and the original file. Covers CLERK-014-R04 to R13.

import ClerkClassify
import ClerkEngine
import ClerkIndex
import ClerkModel
import ClerkText
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import PDFKit
import Testing

/// Scanned test PDFs for the engine: each page one 300 dpi colour JPEG with two lines of text.
enum EngineScanPdf {
    struct WriteError: Error {}

    /// The words of the invisible text layer that `write(to:pages:textLayer:)` adds.
    static let layerText = "Scanner layer words"

    static func write(to url: URL, pages: Int = 2, textLayer: Bool = false) throws {
        var box = CGRect(x: 0, y: 0, width: 612, height: 792)
        guard let pdf = CGContext(url as CFURL, mediaBox: &box, nil) else { throw WriteError() }
        let image = try jpeg()
        for _ in 0..<pages {
            pdf.beginPDFPage(nil)
            pdf.draw(image, in: box)
            if textLayer { drawTextLayer(layerText, in: pdf) }
            pdf.endPDFPage()
        }
        pdf.closePDF()
    }

    /// Draws `text` as an invisible line near the top of the page, as a scanner's text layer does.
    static func drawTextLayer(_ text: String, in pdf: CGContext) {
        let font = CTFontCreateWithName("Helvetica" as CFString, 18, nil)
        let attributes = [NSAttributedString.Key(kCTFontAttributeName as String): font]
        pdf.saveGState()
        pdf.setTextDrawingMode(.invisible)
        pdf.textPosition = CGPoint(x: 72, y: 700)
        CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes)), pdf)
        pdf.restoreGState()
    }

    private static func jpeg() throws -> CGImage {
        guard let context = CGContext(
            data: nil, width: 2550, height: 3300, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
            throw WriteError()
        }
        context.setFillColor(CGColor(red: 1, green: 0.95, blue: 0.85, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 2550, height: 3300))
        let font = CTFontCreateWithName("Helvetica" as CFString, 75, nil)
        for (index, text) in ["Citizens Bank", "Statement date: March 31, 2021"].enumerated() {
            let attributes = [NSAttributedString.Key(kCTFontAttributeName as String): font]
            context.textPosition = CGPoint(x: 300, y: 3000 - 150 * index)
            CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes)), context)
        }
        let data = NSMutableData()
        guard let made = context.makeImage(),
              let destination = CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil) else {
            throw WriteError()
        }
        CGImageDestinationAddImage(destination, made, [kCGImageDestinationLossyCompressionQuality: 0.95] as CFDictionary)
        guard CGImageDestinationFinalize(destination), let provider = CGDataProvider(data: data),
              let image = CGImage(jpegDataProviderSource: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else {
            throw WriteError()
        }
        return image
    }
}

/// Lines at fixed places, in place of Vision.
struct EngineFixedLines: PageLineRecognizer {
    func recognizeLines(in image: CGImage) throws -> [RecognizedLine] {
        [RecognizedLine(text: "Citizens Bank", box: CGRect(x: 0.12, y: 0.9, width: 0.3, height: 0.02))]
    }
}

@Suite struct PDFShrinkTests {

    static let vendored = BundledQPDF(executable: URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Vendor/qpdf/qpdf"))

    static let all = CompressionSettings(
        lossless: true, compressImages: true, level: .balanced, grayscale: false, searchable: true, original: .keepCopy)

    private static func appData() -> ClerkAppData {
        ClerkAppData(originalFingerprint: "abc", originalByteSize: 1, filingData: FilingData(
            originalFilename: "scan.pdf", category: "Banks"))
    }

    @Test func aScanIsSmallerSearchableAndMarked() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let source = folder.url.appendingPathComponent("scan.pdf")
        try EngineScanPdf.write(to: source)

        let result = try #require(await PDFShrink.shrink(
            source, settings: Self.all, tags: ["bank"], appData: Self.appData(), qpdf: Self.vendored,
            recognizer: EngineFixedLines()))

        #expect(result.sizeAfter < result.sizeBefore)
        let document = try #require(PDFDocument(url: result.file))
        #expect(document.pageCount == 2)
        #expect(document.page(at: 1)?.string?.contains("Citizens Bank") == true)
        let mark = try #require(PDFFacts.read(result.file).appData?.compression)
        #expect(mark.steps == ["images", "searchable", "lossless"])
        #expect(mark.level == "balanced")
        #expect(mark.sizeBefore == result.sizeBefore)
        #expect(PDFFacts.read(result.file).keywords.contains("bank"))
        #expect(result.reasonSuffix.hasPrefix("Made smaller: "))
    }

    @Test func aScanWithATextLayerIsSmallerAndKeepsItsText() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let source = folder.url.appendingPathComponent("scan.pdf")
        try EngineScanPdf.write(to: source, textLayer: true)
        let settings = CompressionSettings(
            lossless: false, compressImages: true, level: .balanced, grayscale: false, searchable: true,
            original: .keepCopy)

        let result = try #require(await PDFShrink.shrink(
            source, settings: settings, tags: [], appData: Self.appData(), qpdf: nil, recognizer: EngineFixedLines()))

        #expect(result.sizeAfter < result.sizeBefore)
        let document = try #require(PDFDocument(url: result.file))
        #expect(document.page(at: 1)?.string?.contains(EngineScanPdf.layerText) == true)
        // The page already had text, so no OCR text was added.
        #expect(document.page(at: 1)?.string?.contains("Citizens Bank") == false)
        #expect(PDFFacts.read(result.file).appData?.compression?.steps == ["images"])
    }

    @Test func grayscaleAloneRedrawsAColourScan() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let source = folder.url.appendingPathComponent("scan.pdf")
        try EngineScanPdf.write(to: source)
        let settings = CompressionSettings(
            lossless: false, compressImages: false, level: .small, grayscale: true, searchable: false,
            original: .keepCopy)

        let result = try #require(await PDFShrink.shrink(
            source, settings: settings, tags: [], appData: Self.appData(), qpdf: nil, recognizer: EngineFixedLines()))

        #expect(result.sizeAfter < result.sizeBefore)
        let mark = try #require(PDFFacts.read(result.file).appData?.compression)
        #expect(mark.steps == ["grayscale"])
        #expect(mark.level == nil)
    }

    @Test func aMarkedPdfIsNeverShrunkAgain() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let source = folder.url.appendingPathComponent("scan.pdf")
        try EngineScanPdf.write(to: source)
        let first = try #require(await PDFShrink.shrink(
            source, settings: Self.all, tags: [], appData: Self.appData(), qpdf: Self.vendored,
            recognizer: EngineFixedLines()))

        let second = await PDFShrink.shrink(
            first.file, settings: Self.all, tags: [], appData: Self.appData(), qpdf: Self.vendored,
            recognizer: EngineFixedLines())

        #expect(second == nil)
    }

    @Test func nothingToDoKeepsTheSource() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let source = folder.url.appendingPathComponent("text.pdf")
        try EngineTestPdf.write(to: source, pages: 2)

        // Off: no step.
        #expect(await PDFShrink.shrink(
            source, settings: .off, tags: [], appData: Self.appData(), qpdf: Self.vendored) == nil)
        // Lossless only, but no qpdf: nothing would change.
        let lossless = CompressionSettings(
            lossless: true, compressImages: false, level: .balanced, grayscale: false, searchable: false, original: .trash)
        #expect(await PDFShrink.shrink(
            source, settings: lossless, tags: [], appData: Self.appData(), qpdf: nil) == nil)
    }

    @Test func aPageAtTheLevelKeepsItsImage() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let source = folder.url.appendingPathComponent("scan.pdf")
        try EngineScanPdf.write(to: source, pages: 1)
        let high = CompressionSettings(
            lossless: false, compressImages: true, level: .high, grayscale: false, searchable: false, original: .trash)

        // The scan is 300 dpi, the level of High: no page changes, so the source is filed as it is.
        #expect(await PDFShrink.shrink(
            source, settings: high, tags: [], appData: Self.appData(), qpdf: nil, recognizer: EngineFixedLines()) == nil)
    }
}

/// The shrink step in a filing run. CLERK-014-T06, T07.
@Suite struct FilingShrinkTests {

    private static let answer = """
        {"document_date":"2021-03-31","date_precision":"day","date_evidence":"March 31, 2021",
        "entity":"Citizens Bank","document_type":"Statement","category":"Banks",
        "filing_reason":"A monthly bank statement.","tags":[]}
        """

    private static func run(_ original: OriginalHandling, in folder: EngineTestFolder) async throws -> PipelineResult {
        let ingest = folder.url.appendingPathComponent("In")
        let archive = folder.url.appendingPathComponent("Archive")
        try FileManager.default.createDirectory(at: ingest, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: archive, withIntermediateDirectories: true)
        let log = try FilingLog(ingestFolder: ingest)
        defer { log.close() }
        let id = UUID()
        let banks = FilingCategory(id: UUID(), profileID: id, name: "Banks", checked: true, removed: false, source: .starter)
        var profile = PipelineProfile(
            ingestFolder: ingest, archiveRoot: archive, categories: [banks],
            otherProfileFolders: [], ocrPageLimit: 25, firstPages: 3)
        var settings = PDFShrinkTests.all
        settings.original = original
        profile.compression = settings
        var pipeline = FilingPipeline(
            preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
            classifier: Classifier(client: FixedModel(text: answer, error: nil)), log: log,
            timeZone: TimeZone(identifier: "UTC") ?? .current)
        pipeline.qpdf = PDFShrinkTests.vendored
        let source = ingest.appendingPathComponent("scan.pdf")
        try EngineScanPdf.write(to: source)
        return try await pipeline.process(source, profile: profile)
    }

    @Test func aKeptOriginalGoesToOriginalCopies() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }

        let result = try await Self.run(.keepCopy, in: folder)

        #expect(result.destination.deletingLastPathComponent().lastPathComponent == "Banks")
        #expect(result.decision.reason.hasPrefix("A monthly bank statement. Made smaller: "))
        #expect(PDFFacts.read(result.destination).appData?.compression != nil)
        let kept = folder.url.appendingPathComponent("In/Original Copies/scan.pdf")
        #expect(FileManager.default.fileExists(atPath: kept.path))
        #expect(!FileManager.default.fileExists(atPath: folder.url.appendingPathComponent("In/scan.pdf").path))
    }

    @Test func aDeletedOriginalIsGone() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }

        let result = try await Self.run(.delete, in: folder)

        #expect(FileManager.default.fileExists(atPath: result.destination.path))
        #expect(!FileManager.default.fileExists(atPath: folder.url.appendingPathComponent("In/scan.pdf").path))
        #expect(!FileManager.default.fileExists(atPath: folder.url.appendingPathComponent("In/Original Copies").path))
    }
}
