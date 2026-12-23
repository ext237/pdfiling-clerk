// needs: swift
// run: swift test --package-path ClerkKit --filter FilingPipelineRenameTests
//
// Acceptance tests of CLERK-004-T10. Protected: the developer does not change this file.
// Covers CLERK-004-R38, R39.

import ClerkClassify
import ClerkEngine
import ClerkIndex
import ClerkModel
import ClerkText
import Foundation
import Testing

@Suite struct FilingPipelineRenameTests {

    private static let answer = """
        {"document_date":"2021-03-31","date_precision":"day","date_evidence":"March 31, 2021",
        "entity":"Citizens Bank","document_type":"Statement","filing_reason":"A monthly bank statement.",
        "category":"Banks","tags":[]}
        """

    private struct Setup {
        let folder: EngineTestFolder
        let ingest: URL
        let archive: URL
        let log: FilingLog
        let index: ArchiveIndex
        let profileID = UUID()

        init() throws {
            folder = try EngineTestFolder()
            ingest = folder.url.appendingPathComponent("In")
            archive = folder.url.appendingPathComponent("Archive")
            try FileManager.default.createDirectory(at: ingest, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: archive.appendingPathComponent("Banks"), withIntermediateDirectories: true)
            log = try FilingLog(ingestFolder: ingest)
            index = try ArchiveIndex(url: folder.url.appendingPathComponent(ArchiveIndex.fileName))
        }

        func profile(rename: Bool) -> PipelineProfile {
            let banks = FilingCategory(id: UUID(), profileID: profileID, name: "Banks", checked: true, removed: false, source: .starter)
            return PipelineProfile(
                ingestFolder: ingest, archiveRoot: archive, categories: [banks],
                otherProfileFolders: [], ocrPageLimit: 25, firstPages: 3, renameFiles: rename)
        }

        func pipeline() -> FilingPipeline {
            FilingPipeline(
                preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
                classifier: Classifier(client: FixedModel(text: FilingPipelineRenameTests.answer, error: nil)),
                log: log, timeZone: TimeZone(identifier: "UTC") ?? .current, index: index, profileID: profileID)
        }

        func scan(_ name: String, pages: Int = 1) throws -> URL {
            let url = ingest.appendingPathComponent(name)
            try EngineTestPdf.write(to: url, pages: pages)
            return url
        }

        func remove() {
            log.close()
            folder.remove()
        }
    }

    @Test func withRenameOffAFiledPdfKeepsItsName() async throws {
        let setup = try Setup()
        defer { setup.remove() }

        let result = try await setup.pipeline().process(try setup.scan("scan 3.pdf"), profile: setup.profile(rename: false))

        #expect(result.decision.outcome == .filed)
        #expect(result.destination.lastPathComponent == "scan 3.pdf")
        #expect(result.destination.deletingLastPathComponent().lastPathComponent == "Banks")
    }

    @Test func withRenameOffATakenNameGetsTheNextNumber() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        try Data("other".utf8).write(to: setup.archive.appendingPathComponent("Banks/scan 3.pdf"))

        let result = try await setup.pipeline().process(try setup.scan("scan 3.pdf"), profile: setup.profile(rename: false))

        #expect(result.destination.lastPathComponent == "scan 3 (2).pdf")
    }

    @Test func aDuplicateGetsTheNameOfItsMatch() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let first = try setup.scan("scan.pdf")
        let bytes = try Data(contentsOf: first)
        _ = try await setup.pipeline().process(first, profile: setup.profile(rename: true))
        let again = setup.ingest.appendingPathComponent("scan 3.pdf")
        try bytes.write(to: again)

        let result = try await setup.pipeline().process(again, profile: setup.profile(rename: true))

        #expect(result.decision.outcome == .possibleDuplicate)
        #expect(result.destination.lastPathComponent == "2021-03-31 - Citizens Bank - Statement.pdf")
        #expect(result.destination.deletingLastPathComponent().lastPathComponent == "Possible Duplicates")
    }

    @Test func withRenameOffADuplicateKeepsItsName() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let first = try setup.scan("scan.pdf")
        let bytes = try Data(contentsOf: first)
        _ = try await setup.pipeline().process(first, profile: setup.profile(rename: false))
        let again = setup.ingest.appendingPathComponent("scan 3.pdf")
        try bytes.write(to: again)

        let result = try await setup.pipeline().process(again, profile: setup.profile(rename: false))

        #expect(result.decision.outcome == .possibleDuplicate)
        #expect(result.destination.lastPathComponent == "scan 3.pdf")
    }
}
