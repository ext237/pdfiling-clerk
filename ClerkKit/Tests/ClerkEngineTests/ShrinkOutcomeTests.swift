// needs: swift
// run: swift test --package-path ClerkKit --filter ShrinkOutcomeTests
//
// CLERK-014-T09. Covers CLERK-014-R09, R14: a PDF filed unchanged after a failed or stopped step says why.
// Protected: the developer does not change this file.

import ClerkClassify
import ClerkEngine
import ClerkIndex
import ClerkModel
import ClerkText
import Foundation
import PDFKit
import Testing

@Suite struct ShrinkOutcomeTests {

    private static func appData() -> ClerkAppData {
        ClerkAppData(originalFingerprint: "abc", originalByteSize: 1, filingData: FilingData(
            originalFilename: "scan.pdf", category: "Banks"))
    }

    @Test func aScanThatIsMadeSmallerIsSmaller() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let source = folder.url.appendingPathComponent("scan.pdf")
        try EngineScanPdf.write(to: source)

        let outcome = await PDFShrink.attempt(
            source, settings: PDFShrinkTests.all, tags: [], appData: Self.appData(), qpdf: nil,
            recognizer: EngineFixedLines())

        let result = try #require(outcome.result)
        #expect(result.sizeAfter < result.sizeBefore)
    }

    @Test func runningOutOfTimeIsAFailureWithTheReason() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let source = folder.url.appendingPathComponent("scan.pdf")
        try EngineScanPdf.write(to: source)

        let outcome = await PDFShrink.attempt(
            source, settings: PDFShrinkTests.all, tags: [], appData: Self.appData(), qpdf: nil,
            recognizer: EngineFixedLines(), timeLimit: 0)

        #expect(outcome == .failed(reason: ShrinkOutcome.timedOut))
    }

    @Test func nothingToDoIsUnchanged() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let source = folder.url.appendingPathComponent("text.pdf")
        try EngineTestPdf.write(to: source, pages: 2)
        let lossless = CompressionSettings(
            lossless: true, compressImages: false, level: .balanced, grayscale: false, searchable: false, original: .trash)

        #expect(await PDFShrink.attempt(
            source, settings: .off, tags: [], appData: Self.appData(), qpdf: nil) == .unchanged)
        #expect(await PDFShrink.attempt(
            source, settings: lossless, tags: [], appData: Self.appData(), qpdf: nil) == .unchanged)
    }

    @Test func aFiledPdfThatRanOutOfTimeSaysWhyInTheReason() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let ingest = folder.url.appendingPathComponent("In")
        let archive = folder.url.appendingPathComponent("Archive")
        try FileManager.default.createDirectory(at: ingest, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: archive, withIntermediateDirectories: true)
        let log = try FilingLog(ingestFolder: ingest)
        defer { log.close() }
        let banks = FilingCategory(id: UUID(), profileID: UUID(), name: "Banks", checked: true, removed: false, source: .starter)
        var profile = PipelineProfile(
            ingestFolder: ingest, archiveRoot: archive, categories: [banks],
            otherProfileFolders: [], ocrPageLimit: 25, firstPages: 3)
        profile.compression = PDFShrinkTests.all
        let answer = """
            {"document_date":"2021-03-31","date_precision":"day","date_evidence":"March 31, 2021",
            "entity":"Citizens Bank","document_type":"Statement","category":"Banks",
            "filing_reason":"A monthly bank statement.","tags":[]}
            """
        var pipeline = FilingPipeline(
            preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
            classifier: Classifier(client: FixedModel(text: answer, error: nil)), log: log,
            timeZone: TimeZone(identifier: "UTC") ?? .current)
        pipeline.shrinkTimeLimit = 0
        let source = ingest.appendingPathComponent("scan.pdf")
        try EngineScanPdf.write(to: source)

        let result = try await pipeline.process(source, profile: profile)

        #expect(result.destination.deletingLastPathComponent().lastPathComponent == "Banks")
        #expect(result.decision.reason == "A monthly bank statement. \(ShrinkOutcome.timedOut)")
        #expect(PDFFacts.read(result.destination).appData?.compression == nil)
        #expect(!FileManager.default.fileExists(atPath: folder.url.appendingPathComponent("In/Original Copies").path))
    }
}
