// needs: swift
// run: swift test --package-path ClerkKit --filter ProcessingControllerTests
//
// Acceptance tests of CLERK-006-T02. Protected: the developer does not change this file.
// Covers CLERK-006-R03, R04, R25, R26, R27, CLERK-004-R01, R10, CLERK-003-R20.
// Real folders and PDFs; the fake recognizer and the fixed model of FilingPipelineTests.

import ClerkClassify
import ClerkEngine
import ClerkModel
import ClerkStorage
import ClerkText
import Foundation
import Testing

@Suite struct ProcessingControllerTests {

    private static let answer = """
        {"document_date":"2021-03-31","date_precision":"day","date_evidence":"March 31, 2021",
        "entity":"Citizens Bank","document_type":"Statement","category":"Banks",
        "filing_reason":"A monthly bank statement.","tags":[]}
        """

    /// Lets a model reach the controller that runs it.
    final class ControllerBox: @unchecked Sendable {
        var controller: ProcessingController?
    }

    /// A model that asks for a pause, then answers.
    struct PausingModel: ModelClient {
        let box: ControllerBox
        var providerAndModel: String { "mock/model" }

        func answer(_ request: ModelRequest) async throws -> String {
            await box.controller?.requestPause()
            return ProcessingControllerTests.answer
        }
    }

    /// Collects the events of a run.
    final class Events: @unchecked Sendable {
        private let lock = NSLock()
        private var list: [RunEvent] = []
        var all: [RunEvent] { lock.withLock { list } }
        func add(_ event: RunEvent) { lock.withLock { list.append(event) } }
    }

    private struct Setup {
        let folder: EngineTestFolder
        let container: URL
        let ingest: URL
        let archive: URL
        let profile: RunProfile

        init() throws {
            folder = try EngineTestFolder()
            container = folder.url.appendingPathComponent("Container")
            ingest = folder.url.appendingPathComponent("In")
            archive = folder.url.appendingPathComponent("Archive")
            for url in [container, ingest, archive] {
                try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            }
            let id = UUID()
            let banks = FilingCategory(id: UUID(), profileID: id, name: "Banks", checked: true, removed: false, source: .starter)
            profile = RunProfile(
                name: "Home", modelName: "qwen3:8b",
                scan: ScanProfile(profileID: id, ingestFolder: ingest, archiveRoot: archive),
                pipeline: PipelineProfile(
                    ingestFolder: ingest, archiveRoot: archive, categories: [banks], otherProfileFolders: [],
                    ocrPageLimit: 25, firstPages: 3))
        }

        /// Writes a PDF with a modification time `age` seconds ago, so the scan sees a complete copy.
        func pdf(_ name: String, age: TimeInterval) throws {
            let url = ingest.appendingPathComponent(name)
            try EngineTestPdf.write(to: url, pages: 1)
            try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-age)], ofItemAtPath: url.path)
        }

        func controller(_ model: @escaping @Sendable () -> any ModelClient) -> ProcessingController {
            ProcessingController(containerURL: container, holder: "app") { _, log in
                FilingPipeline(
                    preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
                    classifier: Classifier(client: model()), log: log, timeZone: TimeZone(identifier: "UTC") ?? .current)
            }
        }

        func filed() -> [String] {
            let banks = archive.appendingPathComponent("Banks")
            return ((try? FileManager.default.contentsOfDirectory(atPath: banks.path)) ?? []).sorted()
        }
    }

    @Test func runFilesEachPdfOldestFirstThenReleasesTheLock() async throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        try setup.pdf("new.pdf", age: 60)
        try setup.pdf("old.pdf", age: 600)
        let events = Events()
        let controller = setup.controller { FixedModel(text: Self.answer, error: nil) }

        let cause = await controller.run(profiles: [setup.profile]) { events.add($0) }

        #expect(cause == .finished)
        #expect(setup.filed() == [
            "2021-03-31 - Citizens Bank - Statement (2).pdf", "2021-03-31 - Citizens Bank - Statement.pdf",
        ])
        let started = events.all.compactMap { event -> String? in
            if case .processing(let name, let profile) = event, profile == "Home" { return name }
            return nil
        }
        #expect(started == ["old.pdf", "new.pdf"])
        #expect(SharedState(containerURL: setup.container).read().state == .off)
        let lock = RunLock(containerURL: setup.container)
        #expect(try lock.acquire(holder: "clerk", processID: 1) == false)
        lock.release()
    }

    @Test func noProfileOrAHeldLockDoesNotStart() async throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        try setup.pdf("a.pdf", age: 60)
        let controller = setup.controller { FixedModel(text: Self.answer, error: nil) }

        #expect(await controller.run(profiles: []) { _ in } == .noProfileEnabled)

        let other = RunLock(containerURL: setup.container)
        _ = try other.acquire(holder: "clerk", processID: 222, now: Date(timeIntervalSince1970: 1_797_940_800))
        let cause = await controller.run(profiles: [setup.profile]) { _ in }
        #expect(cause == .lockHeld(RunLockHolder(holder: "clerk", processID: 222, startedAt: Date(timeIntervalSince1970: 1_797_940_800))))
        other.release()
        #expect(FileManager.default.fileExists(atPath: setup.ingest.appendingPathComponent("a.pdf").path))
    }

    @Test func modelFailureTurnsProcessingOffAndKeepsThePdf() async throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        try setup.pdf("a.pdf", age: 60)
        let controller = setup.controller {
            FixedModel(text: "", error: OllamaError.notRunning(address: "http://localhost:11434"))
        }

        let cause = await controller.run(profiles: [setup.profile]) { _ in }

        #expect(cause == .modelNotAvailable(modelName: "qwen3:8b"))
        #expect(FileManager.default.fileExists(atPath: setup.ingest.appendingPathComponent("a.pdf").path))
        #expect(SharedState(containerURL: setup.container).read().state == .off)
    }

    @Test func pauseStopsAfterTheCurrentPdf() async throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        try setup.pdf("first.pdf", age: 600)
        try setup.pdf("second.pdf", age: 60)
        let box = ControllerBox()
        let controller = setup.controller { PausingModel(box: box) }
        box.controller = controller

        let cause = await controller.run(profiles: [setup.profile]) { _ in }

        #expect(cause == .paused)
        #expect(setup.filed() == ["2021-03-31 - Citizens Bank - Statement.pdf"])
        #expect(FileManager.default.fileExists(atPath: setup.ingest.appendingPathComponent("second.pdf").path))
        #expect(SharedState(containerURL: setup.container).read().state == .off)
    }
}
