// needs: swift
// run: swift test --package-path ClerkKit --filter ProcessingControllerHistoryTests
//
// Covers CLERK-004-R30 (the log is in the container) and CLERK-009-R31 (each moved PDF is in the history).

import ClerkClassify
import ClerkEngine
import ClerkIndex
import ClerkModel
import ClerkText
import Foundation
import Testing

@Suite struct ProcessingControllerHistoryTests {

    private static let answer = """
        {"document_date":"2021-03-31","date_precision":"day","date_evidence":"March 31, 2021",
        "entity":"Citizens Bank","document_type":"Statement","category":"Banks",
        "filing_reason":"A monthly bank statement.","tags":[]}
        """

    @Test func aMovedPdfIsInTheHistoryAndTheLogIsInTheContainer() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let container = folder.url.appendingPathComponent("Container")
        let ingest = folder.url.appendingPathComponent("In")
        let archive = folder.url.appendingPathComponent("Archive")
        for url in [container, ingest, archive] {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        let profileID = UUID()
        let banks = FilingCategory(
            id: UUID(), profileID: profileID, name: "Banks", checked: true, removed: false, source: .starter)
        let profile = RunProfile(
            name: "Home", modelName: "m",
            scan: ScanProfile(profileID: profileID, ingestFolder: ingest, archiveRoot: archive),
            pipeline: PipelineProfile(
                ingestFolder: ingest, archiveRoot: archive, categories: [banks], otherProfileFolders: [],
                ocrPageLimit: 25, firstPages: 3))
        let source = ingest.appendingPathComponent("scan 3.pdf")
        try EngineTestPdf.write(to: source, pages: 1)
        try FileManager.default.setAttributes(
            [.modificationDate: Date().addingTimeInterval(-60)], ofItemAtPath: source.path)
        let history = try FilingHistory(url: container.appendingPathComponent(FilingHistory.fileName))
        let controller = ProcessingController(containerURL: container, holder: "app", history: history) { _, log in
            FilingPipeline(
                preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
                classifier: Classifier(client: FixedModel(text: Self.answer, error: nil)), log: log,
                timeZone: TimeZone(identifier: "UTC") ?? .current)
        }

        #expect(await controller.run(profiles: [profile]) { _ in } == .finished)

        let entries = try history.page(profileID: nil, search: "", before: nil, limit: 10)
        #expect(entries.count == 1)
        #expect(entries.first?.oldName == "scan 3.pdf")
        #expect(entries.first?.newLocation == "Banks/2021-03-31 - Citizens Bank - Statement.pdf")
        #expect(entries.first?.profileName == "Home")
        #expect(entries.first?.outcome == .filed)
        #expect(FileManager.default.fileExists(atPath: entries.first?.path ?? ""))
        #expect(!FileManager.default.fileExists(atPath: ingest.appendingPathComponent(FilingLog.fileName).path))
        let logURL = try FilingLog.containerLog(containerURL: container, profileID: profileID)
        #expect(try FilingLog.read(fileURL: logURL).records.last?.outcome == .filed)
    }

    /// The history keeps no account number or amount, as the move log.
    @Test func theHistoryReasonIsRedacted() {
        let ingest = URL(fileURLWithPath: "/tmp/In")
        let profile = RunProfile(
            name: "Home", modelName: "m",
            scan: ScanProfile(profileID: UUID(), ingestFolder: ingest, archiveRoot: URL(fileURLWithPath: "/tmp/Archive")),
            pipeline: PipelineProfile(
                ingestFolder: ingest, archiveRoot: URL(fileURLWithPath: "/tmp/Archive"), categories: [],
                otherProfileFolders: [], ocrPageLimit: 25, firstPages: 3))
        let decision = FilingDecision(
            place: .category("Banks"), outcome: .filed, reason: "Statement of account 12345678 for $1,234.56.")
        let result = PipelineResult(
            destination: URL(fileURLWithPath: "/tmp/Archive/Banks/a.pdf"), decision: decision, newCategory: nil)

        let entry = HistoryEntry.moved(from: ingest.appendingPathComponent("a.pdf"), result: result, profile: profile, now: Date())

        #expect(entry.reason == LogRedaction.redact(decision.reason))
        #expect(!entry.reason.contains("12345678"))
    }

    @Test func aPdfInAReservedFolderIsShownUnderTheIngestFolder() {
        let ingest = URL(fileURLWithPath: "/tmp/In")
        let profile = PipelineProfile(
            ingestFolder: ingest, archiveRoot: URL(fileURLWithPath: "/tmp/Archive"), categories: [],
            otherProfileFolders: [], ocrPageLimit: 25, firstPages: 3)

        #expect(HistoryEntry.location(of: ingest.appendingPathComponent("needs-review/scan.pdf"), profile: profile)
            == "needs-review/scan.pdf")
    }
}
