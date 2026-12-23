// needs: swift
// run: swift test --package-path ClerkKit --filter StagedMoveTests
//
// Acceptance tests of CLERK-004-T08-SUB2. Protected: the developer does not change this file.
// Covers CLERK-004-R18, R21, R22, R23, R24, R25, R34. Automates the move part of CLERK-004-S03.
// Each test makes In/ and Archive/ in a new temporary folder, and a real PDF.

import ClerkEngine
import ClerkModel
import Foundation
import Testing

@Suite struct StagedMoveTests {

    private struct Setup {
        let folder: EngineTestFolder
        let ingest: URL
        let banks: URL
        let source: URL
        let fingerprint: String
        let log: FilingLog

        init() throws {
            folder = try EngineTestFolder()
            ingest = folder.url.appendingPathComponent("In")
            banks = folder.url.appendingPathComponent("Archive/Banks")
            try FileManager.default.createDirectory(at: ingest, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(
                at: folder.url.appendingPathComponent("Archive"), withIntermediateDirectories: true)
            source = ingest.appendingPathComponent("scan.pdf")
            try EngineTestPdf.write(to: source, pages: 2)
            fingerprint = try #require(FileSteps.sha256(of: source))
            log = try FilingLog(ingestFolder: ingest)
        }

        func plan(fingerprint: String? = nil, folder: URL? = nil) -> MovePlan {
            MovePlan(
                operationID: UUID(), source: source, sourceFingerprint: fingerprint ?? self.fingerprint,
                folder: folder ?? banks, outcome: .filed, reason: "A monthly bank statement.",
                providerAndModel: "ollama/qwen3:8b")
        }

        func records() throws -> [LogRecord] {
            try FilingLog.read(ingestFolder: ingest).records
        }

        func stagingLeft(in folder: URL) -> Bool {
            let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
            return names.contains { $0.hasPrefix(".clerk-staging-") }
        }

        func remove() {
            log.close()
            folder.remove()
        }
    }

    private static func name(_ suffix: Int) -> String? {
        suffix == 1 ? "2021-03-31 - Citizens Bank - Statement.pdf" : "2021-03-31 - Citizens Bank - Statement (\(suffix)).pdf"
    }

    @Test func movesAndLogsInOrder() throws {
        let setup = try Setup()
        defer { setup.remove() }
        let bytes = try Data(contentsOf: setup.source)
        let plan = setup.plan()

        let published = try StagedMove(log: setup.log).move(plan, name: Self.name)

        #expect(published.lastPathComponent == "2021-03-31 - Citizens Bank - Statement.pdf")
        #expect(published.deletingLastPathComponent().lastPathComponent == "Banks")
        #expect(try Data(contentsOf: published) == bytes)
        #expect(!FileManager.default.fileExists(atPath: setup.source.path))
        #expect(!setup.stagingLeft(in: setup.banks))

        let records = try setup.records()
        try #require(records.count == 3)
        #expect(records.map(\.recordType) == [.intent, .staged, .result])
        #expect(Set(records.map(\.operationID)) == [plan.operationID])
        #expect(records.allSatisfy { $0.sourcePath == setup.source.path && $0.sourceFingerprint == setup.fingerprint })
        #expect(records[0].plannedDestination == setup.banks.appendingPathComponent("2021-03-31 - Citizens Bank - Statement.pdf").path)
        #expect(records[1].stagedFingerprint == setup.fingerprint)
        #expect(records[2].finalDestination == published.path)
        #expect(records[2].outcome == .filed)
        #expect(records[2].reason == "A monthly bank statement.")
        #expect(records[2].folderCreated == true)
        #expect(records[2].providerAndModel == "ollama/qwen3:8b")
    }

    @Test func takenNameGetsTheNextSuffix() throws {
        let setup = try Setup()
        defer { setup.remove() }
        try FileManager.default.createDirectory(at: setup.banks, withIntermediateDirectories: true)
        let taken = setup.banks.appendingPathComponent("2021-03-31 - Citizens Bank - Statement.pdf")
        try Data("old".utf8).write(to: taken)

        let published = try StagedMove(log: setup.log).move(setup.plan(), name: Self.name)

        #expect(published.lastPathComponent == "2021-03-31 - Citizens Bank - Statement (2).pdf")
        #expect(try Data(contentsOf: taken) == Data("old".utf8))
        #expect(try setup.records().last?.folderCreated == false)
    }

    @Test func failedStepKeepsTheSourceAndLogsError() throws {
        let setup = try Setup()
        defer { setup.remove() }
        // A wrong fingerprint: the staged copy does not verify.
        #expect(throws: StagedMoveError.self) {
            try StagedMove(log: setup.log).move(setup.plan(fingerprint: String(repeating: "0", count: 64)), name: Self.name)
        }
        #expect(FileManager.default.fileExists(atPath: setup.source.path))
        #expect(!setup.stagingLeft(in: setup.banks))
        #expect(!FileManager.default.fileExists(atPath: setup.banks.appendingPathComponent("2021-03-31 - Citizens Bank - Statement.pdf").path))

        // A file where the folder should be: the folder cannot be made.
        let blocker = setup.folder.url.appendingPathComponent("Archive/Taxes")
        try Data("x".utf8).write(to: blocker)
        #expect(throws: StagedMoveError.self) {
            try StagedMove(log: setup.log).move(setup.plan(folder: blocker), name: Self.name)
        }
        #expect(FileManager.default.fileExists(atPath: setup.source.path))

        let records = try setup.records()
        try #require(records.count == 4)
        #expect(records.map(\.recordType) == [.intent, .result, .intent, .result])
        #expect(records[1].outcome == .error)
        #expect(records[3].outcome == .error)
        #expect(records[1].reason?.isEmpty == false)
    }

    @Test func unwritableLogStopsEachChange() throws {
        let setup = try Setup()
        defer { setup.remove() }
        setup.log.close()

        #expect(throws: StagedMoveError.logUnwritable) {
            try StagedMove(log: setup.log).move(setup.plan(), name: Self.name)
        }
        #expect(FileManager.default.fileExists(atPath: setup.source.path))
        #expect(!FileManager.default.fileExists(atPath: setup.banks.path))
    }
}
