// needs: swift
// run: swift test --package-path ClerkKit --filter ConvertFilingTests
//
// CLERK-015-T09. Covers CLERK-015-R08, R09. Protected: the developer does not change this file.

import ClerkClassify
import ClerkEngine
import ClerkIndex
import ClerkModel
import ClerkText
import Foundation
import PDFKit
import Testing

@Suite struct ConvertFilingTests {

    private static let answer = """
        {"document_date":"2021-03-31","date_precision":"day","date_evidence":"March 31, 2021",
        "entity":"Citizens Bank","document_type":"Statement","category":"Banks",
        "filing_reason":"A monthly bank statement.","tags":["bank"]}
        """

    private static func run(file name: String, contents: Data, in folder: EngineTestFolder) async throws -> PipelineResult {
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
        var compression = CompressionSettings.off
        compression.original = .keepCopy
        profile.compression = compression
        profile.conversion = ConversionSettings(images: true, documents: true, emails: true)
        let pipeline = FilingPipeline(
            preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
            classifier: Classifier(client: FixedModel(text: answer, error: nil)), log: log,
            timeZone: TimeZone(identifier: "UTC") ?? .current)
        let source = ingest.appendingPathComponent(name)
        try contents.write(to: source)
        return try await pipeline.process(source, profile: profile)
    }

    @Test func aTextFileIsFiledAsAPdfAndTheOriginalIsKept() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let text = "Citizens Bank\nStatement date: March 31, 2021\nBalance: 1,000.00"

        let result = try await Self.run(file: "statement.txt", contents: Data(text.utf8), in: folder)

        #expect(result.destination.deletingLastPathComponent().lastPathComponent == "Banks")
        #expect(result.destination.pathExtension == "pdf")
        #expect(PDFDocument(url: result.destination)?.string?.contains("Citizens Bank") == true)
        #expect(result.decision.reason == "A monthly bank statement. Converted to PDF from a text document file.")
        let facts = PDFFacts.read(result.destination)
        #expect(facts.appData?.filingData.originalFilename == "statement.txt")
        #expect(facts.keywords.contains("bank"))
        let kept = folder.url.appendingPathComponent("In/Original Copies/statement.txt")
        #expect(FileManager.default.fileExists(atPath: kept.path))
        #expect(!FileManager.default.fileExists(atPath: folder.url.appendingPathComponent("In/statement.txt").path))
    }

    @Test func aFileThatCannotBeConvertedStaysInPlace() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }

        await #expect(throws: StagedMoveError.fileStep(reason: "The file could not be turned into a PDF.")) {
            _ = try await Self.run(file: "broken.png", contents: Data("not a picture".utf8), in: folder)
        }
        #expect(FileManager.default.fileExists(atPath: folder.url.appendingPathComponent("In/broken.png").path))
        #expect(!FileManager.default.fileExists(atPath: folder.url.appendingPathComponent("Archive/Banks").path))
    }
}
