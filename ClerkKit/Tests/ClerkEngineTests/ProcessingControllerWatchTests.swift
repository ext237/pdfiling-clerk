// run: swift test --package-path ClerkKit --filter ProcessingControllerWatchTests
//
// A watching run (the app's Start switch) stays on while no PDF waits, files a PDF that
// arrives later, and stops only when a pause is asked.

import ClerkClassify
import ClerkEngine
import ClerkModel
import ClerkText
import Foundation
import Testing

@Suite struct ProcessingControllerWatchTests {

    private static let answer = """
        {"document_date":"2021-03-31","date_precision":"day","date_evidence":"March 31, 2021",
        "entity":"Citizens Bank","document_type":"Statement","category":"Banks",
        "filing_reason":"A monthly bank statement.","tags":[]}
        """

    final class Events: @unchecked Sendable {
        private let lock = NSLock()
        private var list: [RunEvent] = []
        var all: [RunEvent] { lock.withLock { list } }
        func add(_ event: RunEvent) { lock.withLock { list.append(event) } }
        var idleCount: Int { all.filter { $0 == .idle }.count }
    }

    /// Waits up to five seconds for `condition`.
    private static func waitFor(_ condition: () -> Bool) async throws {
        for _ in 0..<100 where !condition() {
            try await Task.sleep(for: .milliseconds(50))
        }
        try #require(condition())
    }

    @Test func aWatchingRunWaitsFilesALaterPdfAndStopsOnlyOnAPause() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let container = folder.url.appendingPathComponent("Container")
        let ingest = folder.url.appendingPathComponent("In")
        let archive = folder.url.appendingPathComponent("Archive")
        for url in [container, ingest, archive] {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        let id = UUID()
        let banks = FilingCategory(id: UUID(), profileID: id, name: "Banks", checked: true, removed: false, source: .starter)
        let profile = RunProfile(
            name: "Home", modelName: "qwen3:8b",
            scan: ScanProfile(profileID: id, ingestFolder: ingest, archiveRoot: archive),
            pipeline: PipelineProfile(
                ingestFolder: ingest, archiveRoot: archive, categories: [banks], otherProfileFolders: [],
                ocrPageLimit: 25, firstPages: 3))
        let controller = ProcessingController(containerURL: container, holder: "app") { _, log in
            FilingPipeline(
                preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
                classifier: Classifier(client: FixedModel(text: Self.answer, error: nil)), log: log,
                timeZone: TimeZone(identifier: "UTC") ?? .current)
        }
        let events = Events()

        let run = Task { await controller.run(profiles: [profile], watch: true) { events.add($0) } }
        // A failed wait must not leave the run watching forever.
        defer { Task { await controller.requestPause() } }

        try await Self.waitFor { events.idleCount == 1 }
        let pdf = ingest.appendingPathComponent("late.pdf")
        try EngineTestPdf.write(to: pdf, pages: 1)
        try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-600)], ofItemAtPath: pdf.path)

        try await Self.waitFor { events.idleCount == 2 }
        await controller.requestPause()
        let cause = await run.value

        #expect(cause == .paused)
        #expect(events.all.first == .idle)
        #expect(events.all.contains(.processing(fileName: "late.pdf", profileName: "Home")))
        #expect(events.all.last == .idle)
        let filed = try FileManager.default.contentsOfDirectory(atPath: archive.appendingPathComponent("Banks").path)
        #expect(filed == ["2021-03-31 - Citizens Bank - Statement.pdf"])
    }

    @Test func aPauseAskedBeforeTheRunStartsStopsIt() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let container = folder.url.appendingPathComponent("Container")
        let ingest = folder.url.appendingPathComponent("In")
        for url in [container, ingest] {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        let id = UUID()
        let profile = RunProfile(
            name: "Home", modelName: "qwen3:8b",
            scan: ScanProfile(profileID: id, ingestFolder: ingest, archiveRoot: ingest),
            pipeline: PipelineProfile(
                ingestFolder: ingest, archiveRoot: ingest, categories: [], otherProfileFolders: [],
                ocrPageLimit: 25, firstPages: 3))
        let controller = ProcessingController(containerURL: container, holder: "app") { _, log in
            FilingPipeline(
                preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
                classifier: Classifier(client: FixedModel(text: Self.answer, error: nil)), log: log)
        }

        await controller.requestPause()
        let cause = await controller.run(profiles: [profile], watch: true) { _ in }

        #expect(cause == .paused)
    }

    @Test func eachPdfUsesTheCategoriesOfTheRefresh() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let container = folder.url.appendingPathComponent("Container")
        let ingest = folder.url.appendingPathComponent("In")
        let archive = folder.url.appendingPathComponent("Archive")
        for url in [container, ingest, archive] {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        let id = UUID()
        let profile = RunProfile(
            name: "Home", modelName: "qwen3:8b",
            scan: ScanProfile(profileID: id, ingestFolder: ingest, archiveRoot: archive),
            pipeline: PipelineProfile(
                ingestFolder: ingest, archiveRoot: archive, categories: [], otherProfileFolders: [],
                ocrPageLimit: 25, firstPages: 3))
        let controller = ProcessingController(containerURL: container, holder: "app") { _, log in
            FilingPipeline(
                preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
                classifier: Classifier(client: FixedModel(text: Self.answer, error: nil)), log: log,
                timeZone: TimeZone(identifier: "UTC") ?? .current)
        }
        let pdf = ingest.appendingPathComponent("a.pdf")
        try EngineTestPdf.write(to: pdf, pages: 1)
        try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-600)], ofItemAtPath: pdf.path)
        let banks = FilingCategory(id: UUID(), profileID: id, name: "Banks", checked: true, removed: false, source: .found)
        let events = Events()

        let cause = await controller.run(profiles: [profile], refreshCategories: { _ in [banks] }) { events.add($0) }

        #expect(cause == .finished)
        #expect(!events.all.contains(.newCategory("Banks", profileName: "Home")))
        #expect(events.all.contains { if case .moved = $0 { return true }; return false })
    }
}
