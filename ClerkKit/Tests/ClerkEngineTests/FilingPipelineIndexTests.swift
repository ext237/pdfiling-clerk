// needs: swift
// run: swift test --package-path ClerkKit --filter FilingPipelineIndexTests
//
// Tests of the index steps of the pipeline. Covers CLERK-005-R02, R03, R06, R17, CLERK-004-R12, R13.
// A fake recognizer and a mock model; real files and a real index.

import ClerkClassify
import ClerkEngine
import ClerkIndex
import ClerkModel
import ClerkText
import Foundation
import Testing

@Suite struct FilingPipelineIndexTests {

    private static let answer = """
        {"document_date":"2021-03-31","date_precision":"day","date_evidence":"March 31, 2021",
        "entity":"Citizens Bank","document_type":"Statement","filing_reason":"A monthly bank statement.",
        "category":"Banks","tags":["bank","Statement","statement"]}
        """

    private struct Setup {
        let folder: EngineTestFolder
        let ingest: URL
        let archive: URL
        let log: FilingLog
        let index: ArchiveIndex
        let profileID = UUID()
        let profile: PipelineProfile

        init() throws {
            folder = try EngineTestFolder()
            ingest = folder.url.appendingPathComponent("In")
            archive = folder.url.appendingPathComponent("Archive")
            try FileManager.default.createDirectory(at: ingest, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: archive.appendingPathComponent("Banks"), withIntermediateDirectories: true)
            log = try FilingLog(ingestFolder: ingest)
            index = try ArchiveIndex(url: folder.url.appendingPathComponent(ArchiveIndex.fileName))
            let categories = [FilingCategory(id: UUID(), profileID: profileID, name: "Banks", checked: true, removed: false, source: .starter)]
            profile = PipelineProfile(
                ingestFolder: ingest, archiveRoot: archive, categories: categories,
                otherProfileFolders: [], ocrPageLimit: 25, firstPages: 3)
        }

        func pipeline(profileID: UUID? = nil, modelFails: Bool = false) -> FilingPipeline {
            FilingPipeline(
                preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
                classifier: Classifier(client: FixedModel(
                    text: FilingPipelineIndexTests.answer, error: modelFails ? .notRunning(address: "test") : nil)),
                log: log, timeZone: TimeZone(identifier: "UTC") ?? .current,
                index: index, profileID: profileID ?? self.profileID)
        }

        func remove() {
            log.close()
            folder.remove()
        }
    }

    @Test func aFiledPdfIsInTheIndexAtOnceWithItsTextAndData() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let source = setup.ingest.appendingPathComponent("scan.pdf")
        try EngineTestPdf.write(to: source, pages: 1)
        let fingerprint = FileSteps.sha256(of: source)

        let result = try await setup.pipeline().process(source, profile: setup.profile)

        #expect(result.decision.outcome == .filed)
        let path = "Banks/2021-03-31 - Citizens Bank - Statement.pdf"
        let entry = try #require(try setup.index.entry(profileID: setup.profileID, path: path))
        // CLERK-005-R11, R13: the filed copy has the tags and the app data, so its fingerprint is new.
        #expect(entry.currentFingerprint == FileSteps.sha256(of: result.destination))
        #expect(entry.currentFingerprint != fingerprint)
        #expect(entry.originalFingerprint == fingerprint)
        #expect(entry.tagsWritten)
        #expect(entry.keywords == ["bank", "Statement"])
        #expect(PDFFacts.read(result.destination).appData?.originalFingerprint == fingerprint)
        #expect(try FilingLog.read(ingestFolder: setup.ingest).records.last?.tagsWritten == true)
        #expect(entry.pageCount == 1)
        #expect(entry.filingData?.originalFilename == "scan.pdf")
        #expect(entry.filingData?.entity == "Citizens Bank")
        #expect(entry.filingData?.category == "Banks")
        #expect(entry.textRead)
        #expect(try setup.index.pageTexts(profileID: setup.profileID, path: path).first?.contains("Citizens Bank") == true)
    }

    @Test func theSamePdfAgainGoesToPossibleDuplicatesWithNoModelRequest() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let first = setup.ingest.appendingPathComponent("scan.pdf")
        try EngineTestPdf.write(to: first, pages: 1)
        let bytes = try Data(contentsOf: first)
        let filed = try await setup.pipeline().process(first, profile: setup.profile)
        let again = setup.ingest.appendingPathComponent("again.pdf")
        try bytes.write(to: again)

        let result = try await setup.pipeline(modelFails: true).process(again, profile: setup.profile)

        #expect(result.decision.outcome == .possibleDuplicate)
        #expect(result.destination.deletingLastPathComponent().lastPathComponent == "Possible Duplicates")
        #expect(result.destination.lastPathComponent == filed.destination.lastPathComponent)
        #expect(!FileManager.default.fileExists(atPath: again.path))
        let records = try FilingLog.read(ingestFolder: setup.ingest).records
        let last = try #require(records.last)
        #expect(last.outcome == .possibleDuplicate)
        #expect(last.duplicateOf.map { URL(fileURLWithPath: $0).lastPathComponent } == filed.destination.lastPathComponent)
    }

    @Test func aPdfPutInTheArchiveInFinderIsFoundAsADuplicate() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let old = setup.archive.appendingPathComponent("Banks/old statement.pdf")
        try EngineTestPdf.write(to: old, pages: 2)
        let source = setup.ingest.appendingPathComponent("scan.pdf")
        try FileManager.default.copyItem(at: old, to: source)

        let result = try await setup.pipeline(modelFails: true).process(source, profile: setup.profile)

        #expect(result.decision.outcome == .possibleDuplicate)
        #expect(try setup.index.entry(profileID: setup.profileID, path: "Banks/old statement.pdf") != nil)
    }

    @Test func theSamePdfInAnotherProfileIsNotADuplicate() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let old = setup.archive.appendingPathComponent("Banks/old statement.pdf")
        try EngineTestPdf.write(to: old, pages: 1)
        _ = try IndexRefresh.refresh(setup.index, profileID: UUID(), archiveRoot: setup.archive)
        let source = setup.ingest.appendingPathComponent("scan.pdf")
        try FileManager.default.copyItem(at: old, to: source)
        try FileManager.default.removeItem(at: old)

        let result = try await setup.pipeline().process(source, profile: setup.profile)

        #expect(result.decision.outcome == .filed)
    }
}

@Suite struct IndexTextFillTests {

    @Test func eachEntryWithNoTextGetsItsTextOneAtATime() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let archive = folder.url.appendingPathComponent("Archive")
        try FileManager.default.createDirectory(at: archive.appendingPathComponent("Banks"), withIntermediateDirectories: true)
        try EngineTestPdf.write(to: archive.appendingPathComponent("Banks/a.pdf"), pages: 1)
        try EngineTestPdf.write(to: archive.appendingPathComponent("Banks/b.pdf"), pages: 2)
        let index = try ArchiveIndex(url: folder.url.appendingPathComponent(ArchiveIndex.fileName))
        let profileID = UUID()
        _ = try IndexRefresh.refresh(index, profileID: profileID, archiveRoot: archive)
        let profile = RunProfile(
            name: "Home", modelName: "m",
            scan: ScanProfile(profileID: profileID, ingestFolder: folder.url.appendingPathComponent("In"), archiveRoot: archive),
            pipeline: PipelineProfile(
                ingestFolder: folder.url.appendingPathComponent("In"), archiveRoot: archive, categories: [],
                otherProfileFolders: [], ocrPageLimit: 25, firstPages: 3))
        let fill = IndexTextFill(index: index, triage: PageTriage(recognizer: FixedRecognizer()))

        #expect(await fill.fillOne(profiles: [profile]))
        #expect(try index.entriesWithoutText(profileID: profileID).count == 1)
        #expect(await fill.fillOne(profiles: [profile]))
        #expect(await fill.fillOne(profiles: [profile]) == false)
        #expect(try index.pageTexts(profileID: profileID, path: "Banks/b.pdf").count == 2)
    }
}

@Suite struct ProcessingControllerIdleWorkTests {

    final class Counter: @unchecked Sendable {
        private let lock = NSLock()
        private var value = 0
        func next() -> Int { lock.withLock { value += 1; return value } }
        var count: Int { lock.withLock { value } }
    }

    @Test func idleWorkRunsWhenNoPdfWaitsUntilItHasNothingLeft() async throws {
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
            name: "Home", modelName: "m",
            scan: ScanProfile(profileID: id, ingestFolder: ingest, archiveRoot: archive),
            pipeline: PipelineProfile(
                ingestFolder: ingest, archiveRoot: archive, categories: [], otherProfileFolders: [],
                ocrPageLimit: 25, firstPages: 3))
        let controller = ProcessingController(containerURL: container, holder: "app") { _, log in
            FilingPipeline(
                preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
                classifier: Classifier(client: FixedModel(text: "{}", error: nil)), log: log)
        }
        let calls = Counter()

        let cause = await controller.run(
            profiles: [profile], idleWork: { _ in calls.next() <= 3 }, onEvent: { _ in })

        #expect(cause == .finished)
        #expect(calls.count == 4)
    }
}
