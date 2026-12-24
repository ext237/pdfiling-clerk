// needs: swift
// run: swift test --package-path ClerkKit --filter FilingPipelineTests
//
// Acceptance tests of CLERK-004-T07-SUB2. Protected: the developer does not change this file.
// Covers CLERK-004-R12, R13, R14, R17, CLERK-007-R04, R11. A fake recognizer and a mock model; real files.

import ClerkClassify
import ClerkEngine
import ClerkModel
import ClerkText
import CoreGraphics
import Foundation
import Testing

@Suite struct FilingPipelineTests {

    private static let answer = """
        {"document_date":"2021-03-31","date_precision":"day","date_evidence":"March 31, 2021",
        "entity":"Citizens Bank","document_type":"Statement","category":"Banks",
        "filing_reason":"A monthly bank statement.","tags":[]}
        """

    private struct Setup {
        let folder: EngineTestFolder
        let ingest: URL
        let archive: URL
        let log: FilingLog
        let profile: PipelineProfile

        init() throws {
            folder = try EngineTestFolder()
            ingest = folder.url.appendingPathComponent("In")
            archive = folder.url.appendingPathComponent("Archive")
            try FileManager.default.createDirectory(at: ingest, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: archive, withIntermediateDirectories: true)
            log = try FilingLog(ingestFolder: ingest)
            let id = UUID()
            let categories = ["Banks", "Taxes"].map {
                FilingCategory(id: UUID(), profileID: id, name: $0, checked: true, removed: false, source: .starter)
            }
            profile = PipelineProfile(
                ingestFolder: ingest, archiveRoot: archive, categories: categories,
                otherProfileFolders: [folder.url.appendingPathComponent("Other")], ocrPageLimit: 25, firstPages: 3)
        }

        func scan(_ name: String = "scan.pdf") throws -> URL {
            let url = ingest.appendingPathComponent(name)
            try EngineTestPdf.write(to: url, pages: 1)
            return url
        }

        func pipeline(_ answer: String, error: OllamaError? = nil) -> FilingPipeline {
            let triage = PageTriage(recognizer: FixedRecognizer())
            return FilingPipeline(
                preparation: TextPreparation(triage: triage),
                classifier: Classifier(client: FixedModel(text: answer, error: error)),
                log: log, timeZone: TimeZone(identifier: "UTC") ?? .current)
        }

        func remove() {
            log.close()
            folder.remove()
        }
    }

    @Test func validPdfIsFiledInItsExistingCategoryFolder() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let existing = setup.archive.appendingPathComponent("banks")
        try FileManager.default.createDirectory(at: existing, withIntermediateDirectories: true)
        let source = try setup.scan()

        let result = try await setup.pipeline(Self.answer).process(source, profile: setup.profile)

        #expect(result.destination.lastPathComponent == "2021-03-31 - Citizens Bank - Statement.pdf")
        #expect(result.destination.deletingLastPathComponent().lastPathComponent == "banks")
        #expect(result.decision.outcome == .filed)
        #expect(result.newCategory == nil)
        #expect(FileManager.default.fileExists(atPath: result.destination.path))
        #expect(!FileManager.default.fileExists(atPath: source.path))
        #expect(!FileManager.default.fileExists(atPath: setup.archive.appendingPathComponent("Banks 2").path))
    }

    @Test func newCategoryIsCreatedAndReported() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let source = try setup.scan()
        let pets = Self.answer.replacingOccurrences(of: "\"Banks\"", with: "\"Pets\"")

        let result = try await setup.pipeline(pets).process(source, profile: setup.profile)

        #expect(result.destination.deletingLastPathComponent().lastPathComponent == "Pets")
        #expect(result.newCategory == "Pets")
        #expect(result.decision.outcome == .filed)
    }

    @Test func problemsGoToReservedFoldersAndKeepTheirName() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let source = try setup.scan("Scan 0042.pdf")
        let taken = setup.ingest.appendingPathComponent("Needs Review/Scan 0042.pdf")
        try FileManager.default.createDirectory(at: taken.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("old".utf8).write(to: taken)

        let result = try await setup.pipeline("not json").process(source, profile: setup.profile)

        #expect(result.destination.path == setup.ingest.appendingPathComponent("Needs Review/Scan 0042 (2).pdf").path)
        #expect(result.decision.outcome == .needsReview)
        #expect(try Data(contentsOf: taken) == Data("old".utf8))

        let bad = setup.ingest.appendingPathComponent("bad.pdf")
        try Data("%PDF-1.7 broken".utf8).write(to: bad)
        let unreadable = try await setup.pipeline(Self.answer).process(bad, profile: setup.profile)
        #expect(unreadable.destination.path == setup.ingest.appendingPathComponent("Needs Review/bad.pdf").path)
    }

    // Owner, 2026-12-24: the reserved folders were renamed. An old folder gets the new name and keeps its PDFs.
    @Test func anOldReservedFolderGetsTheNewName() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let old = setup.ingest.appendingPathComponent("needs-review/old.pdf")
        try FileManager.default.createDirectory(at: old.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("old".utf8).write(to: old)
        let source = try setup.scan("Scan 0042.pdf")

        let result = try await setup.pipeline("not json").process(source, profile: setup.profile)

        let folder = setup.ingest.appendingPathComponent("Needs Review")
        #expect(result.destination.deletingLastPathComponent().lastPathComponent == "Needs Review")
        #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent("old.pdf").path))
        #expect(!FileManager.default.fileExists(atPath: old.deletingLastPathComponent().path))
    }

    @Test func modelFailureLeavesThePdfInPlace() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let source = try setup.scan()

        await #expect(throws: OllamaError.notRunning(address: "http://localhost:11434")) {
            _ = try await setup.pipeline("", error: OllamaError.notRunning(address: "http://localhost:11434"))
                .process(source, profile: setup.profile)
        }
        #expect(FileManager.default.fileExists(atPath: source.path))
        #expect(try FilingLog.read(ingestFolder: setup.ingest).records.isEmpty)
    }
}

/// OCR that reads the same text on each page.
struct FixedRecognizer: PageTextRecognizer {
    func recognizeText(in image: CGImage) throws -> String {
        "Citizens Bank\nStatement date: March 31, 2021"
    }
}

/// A model that gives one fixed answer, or throws one fixed error.
struct FixedModel: ModelClient {
    let text: String
    let error: OllamaError?

    var providerAndModel: String { "mock/model" }

    func answer(_ request: ModelRequest) async throws -> String {
        if let error { throw error }
        return text
    }
}
