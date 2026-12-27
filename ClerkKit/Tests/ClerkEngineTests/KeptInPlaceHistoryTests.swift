// needs: swift
// run: swift test --package-path ClerkKit --filter KeptInPlaceHistoryTests
//
// CLERK-015-T15. Covers CLERK-015-R09: a file left in place is in the Filing Log with the reason.
// Protected: the developer does not change this file.

import ClerkClassify
import ClerkEngine
import ClerkIndex
import ClerkModel
import ClerkText
import Foundation
import Testing

@Suite struct KeptInPlaceHistoryTests {

    private static let answer = """
        {"document_date":"2021-03-31","date_precision":"day","date_evidence":"March 31, 2021",
        "entity":"Citizens Bank","document_type":"Statement","category":"Banks",
        "filing_reason":"A monthly bank statement.","tags":[]}
        """

    private static func profile(ingest: URL, archive: URL) -> RunProfile {
        let profileID = UUID()
        let banks = FilingCategory(
            id: UUID(), profileID: profileID, name: "Banks", checked: true, removed: false, source: .starter)
        var pipeline = PipelineProfile(
            ingestFolder: ingest, archiveRoot: archive, categories: [banks], otherProfileFolders: [],
            ocrPageLimit: 25, firstPages: 3)
        pipeline.conversion = ConversionSettings(images: true, documents: false, emails: false)
        return RunProfile(
            name: "Home", modelName: "m",
            scan: ScanProfile(profileID: profileID, ingestFolder: ingest, archiveRoot: archive, extensions: ["pdf", "png"]),
            pipeline: pipeline)
    }

    @Test func aFileThatCannotBeConvertedIsInTheHistoryWithTheReason() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let container = folder.url.appendingPathComponent("Container")
        let ingest = folder.url.appendingPathComponent("In")
        let archive = folder.url.appendingPathComponent("Archive")
        for url in [container, ingest, archive] {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        let profile = Self.profile(ingest: ingest, archive: archive)
        let source = ingest.appendingPathComponent("broken.png")
        try Data("not a picture".utf8).write(to: source)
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
        #expect(entries.first?.oldName == "broken.png")
        #expect(entries.first?.newLocation == "broken.png")
        #expect(entries.first.map { URL(fileURLWithPath: $0.path).resolvingSymlinksInPath() } == source.resolvingSymlinksInPath())
        #expect(entries.first?.outcome == .error)
        #expect(entries.first?.reason == "The file could not be turned into a PDF.")
        #expect(entries.first?.profileName == "Home")
        #expect(FileManager.default.fileExists(atPath: source.path))
    }

    @Test func aKeptEntryHasTheFileInPlaceAndARedactedReason() {
        let ingest = URL(fileURLWithPath: "/tmp/In")
        let profile = Self.profile(ingest: ingest, archive: URL(fileURLWithPath: "/tmp/Archive"))
        let file = ingest.appendingPathComponent("letters/note.txt")

        let entry = HistoryEntry.kept(file, reason: "Account 12345678 could not be read.", profile: profile, now: Date(timeIntervalSince1970: 100))

        #expect(entry.time == 100)
        #expect(entry.profileID == profile.scan.profileID)
        #expect(entry.oldName == "note.txt")
        #expect(entry.newLocation == "letters/note.txt")
        #expect(entry.path == file.path)
        #expect(entry.outcome == .error)
        #expect(entry.filedBy.isEmpty)
        #expect(!entry.reason.contains("12345678"))
    }
}
