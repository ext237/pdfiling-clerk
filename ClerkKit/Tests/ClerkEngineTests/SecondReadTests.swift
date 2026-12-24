// needs: swift
// run: swift test --package-path ClerkKit --filter SecondReadTests
//
// Acceptance tests of CLERK-002-T09 and CLERK-003-T09. Protected: the developer does not change this file.
// The second read before needs-review: PROJECT.md, milestone 3 to-do.

import ClerkClassify
import ClerkEngine
import ClerkModel
import ClerkText
import Foundation
import Testing

@Suite struct SecondReadTests {

    private static let noDate = """
        {"document_date":null,"date_precision":"none","date_evidence":null,
        "entity":"Citizens Bank","document_type":"Statement","filing_reason":"A monthly bank statement.",
        "category":"Banks","tags":[]}
        """
    private static let withDate = """
        {"document_date":"2021-03-31","date_precision":"day","date_evidence":"March 31, 2021",
        "entity":"Citizens Bank","document_type":"Statement","filing_reason":"A monthly bank statement.",
        "category":"Banks","tags":[]}
        """

    private static let nothing = """
        {"document_date":null,"date_precision":"none","date_evidence":null,
        "entity":null,"document_type":null,"filing_reason":"A blank page.",
        "category":"Banks","tags":[]}
        """

    /// A model that gives its answers in order, the last one again when they run out, and keeps each request.
    final class SequenceModel: ModelClient, @unchecked Sendable {
        private let lock = NSLock()
        private let answers: [String]
        private var seen: [ModelRequest] = []
        init(_ answers: [String]) { self.answers = answers }
        var providerAndModel: String { "mock/model" }
        var requests: [ModelRequest] { lock.withLock { seen } }
        func answer(_ request: ModelRequest) async throws -> String {
            lock.withLock {
                seen.append(request)
                return answers[min(seen.count, answers.count) - 1]
            }
        }
    }

    private struct Setup {
        let folder: EngineTestFolder
        let ingest: URL
        let log: FilingLog
        let profile: PipelineProfile

        init() throws {
            folder = try EngineTestFolder()
            ingest = folder.url.appendingPathComponent("In")
            let archive = folder.url.appendingPathComponent("Archive")
            try FileManager.default.createDirectory(at: ingest, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: archive, withIntermediateDirectories: true)
            log = try FilingLog(ingestFolder: ingest)
            let id = UUID()
            let banks = FilingCategory(id: UUID(), profileID: id, name: "Banks", checked: true, removed: false, source: .starter)
            profile = PipelineProfile(
                ingestFolder: ingest, archiveRoot: archive, categories: [banks],
                otherProfileFolders: [], ocrPageLimit: 25, firstPages: 3)
        }

        func process(_ model: SequenceModel, pages: Int = 6) async throws -> PipelineResult {
            let url = ingest.appendingPathComponent("scan.pdf")
            try EngineTestPdf.write(to: url, pages: pages)
            let pipeline = FilingPipeline(
                preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
                classifier: Classifier(client: model), log: log, timeZone: TimeZone(identifier: "UTC") ?? .current)
            return try await pipeline.process(url, profile: profile)
        }

        func remove() {
            log.close()
            folder.remove()
        }
    }

    @Test func theSecondReadPagesAreTheFirstTwoAndTheLastTwo() {
        #expect(PageTriage.secondReadPages(pageCount: 0) == [])
        #expect(PageTriage.secondReadPages(pageCount: 1) == [1])
        #expect(PageTriage.secondReadPages(pageCount: 3) == [1, 2, 3])
        #expect(PageTriage.secondReadPages(pageCount: 4) == [1, 2, 3, 4])
        #expect(PageTriage.secondReadPages(pageCount: 10) == [1, 2, 9, 10])
    }

    @Test func recognizeReadsEachNamedPageWithOcr() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent("a.pdf")
        try EngineTestPdf.write(to: url, pages: 5)

        let pages = await PageTriage(recognizer: FixedRecognizer()).recognize(fileAt: url, pageNumbers: [1, 2, 4, 5, 9])

        #expect(pages.map(\.pageNumber) == [1, 2, 4, 5])
        #expect(pages.allSatisfy { $0.textSource == .ocr && $0.text?.contains("Citizens Bank") == true })
    }

    @Test func aPdfWithAMissingPartIsReadAgainAndUsesTheMoreCompleteAnswer() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let model = SequenceModel([Self.noDate, Self.withDate])

        let result = try await setup.process(model)

        #expect(result.decision.outcome == .filed)
        #expect(model.requests.count == 2)
        let second = try #require(model.requests.last)
        #expect(second.input.contains(FilingPipeline.secondReadHeading))
        #expect(!(model.requests.first?.input.contains(FilingPipeline.secondReadHeading) ?? true))
    }

    // Owner, 2026-12-24: a PDF with a missing part is filed. A second answer that finds no more keeps the first.
    @Test func aSecondAnswerThatFindsNoMoreKeepsTheFirst() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let model = SequenceModel([Self.noDate])

        let result = try await setup.process(model)

        #expect(result.decision.outcome == .filed)
        #expect(result.destination.lastPathComponent == "Date Unknown - Citizens Bank - Statement.pdf")
        #expect(model.requests.count == 2)
    }

    @Test func aSecondAnswerThatStillFindsNothingGoesToNeedsReview() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let model = SequenceModel([Self.nothing])

        let result = try await setup.process(model)

        #expect(result.decision.outcome == .needsReview)
        #expect(result.decision.reason.hasPrefix("The model found no date, issuer or document type."))
        #expect(result.destination.deletingLastPathComponent().lastPathComponent == "Needs Review")
        #expect(model.requests.count == 2)
    }

    @Test func aCompleteFirstAnswerMakesOneModelRequest() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let model = SequenceModel([Self.withDate])

        let result = try await setup.process(model)

        #expect(result.decision.outcome == .filed)
        #expect(model.requests.count == 1)
    }
}
