// needs: swift
// run: swift test --package-path ClerkKit --filter FilingLogModelTests
//
// Acceptance tests of CLERK-009-T02. Protected: the developer does not change this file.
// Covers CLERK-009-R32, R33, R34, R35.

import ClerkApp
import ClerkIndex
import ClerkModel
import Foundation
import Testing

@MainActor @Suite struct FilingLogModelTests {

    final class Revealed: @unchecked Sendable {
        var paths: [String] = []
    }

    nonisolated private static let home = ProfileChoice(id: UUID(), name: "Home")
    nonisolated private static let work = ProfileChoice(id: UUID(), name: "Work")

    private static func makeHistory(_ folder: URL, count: Int) throws -> FilingHistory {
        let history = try FilingHistory(url: folder.appendingPathComponent(FilingHistory.fileName))
        try history.transaction {
            for number in 0..<count {
                let profile = number.isMultiple(of: 2) ? home : work
                try history.add(HistoryEntry(
                    time: Double(number), profileID: profile.id, profileName: profile.name,
                    oldName: "scan \(number).pdf", newLocation: "Banks/statement \(number).pdf",
                    path: "/nowhere/statement \(number).pdf", outcome: .filed, reason: "A statement."))
            }
        }
        return history
    }

    private static func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("FilingLogModel-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func theFirstPageLoadsThenTheNextWhenTheLastRowAppears() throws {
        let url = try Self.folder()
        defer { try? FileManager.default.removeItem(at: url) }
        let model = FilingLogModel(
            history: try Self.makeHistory(url, count: 250), loadProfiles: { [Self.home, Self.work] },
            reveal: { _ in true })

        model.reload()
        #expect(model.profiles == [Self.home, Self.work])
        #expect(model.entries.count == 100)
        #expect(model.entries.first?.oldName == "scan 249.pdf")
        #expect(model.hasMore)

        model.entryAppeared(model.entries[10])
        #expect(model.entries.count == 100)
        model.entryAppeared(model.entries[99])
        #expect(model.entries.count == 200)
        model.entryAppeared(model.entries[199])
        #expect(model.entries.count == 250)
        #expect(model.entries.last?.oldName == "scan 0.pdf")
        #expect(!model.hasMore)
        model.entryAppeared(model.entries[249])
        #expect(model.entries.count == 250)
    }

    @Test func theSearchAndTheProfileFilterLoadTheFirstPageAgain() throws {
        let url = try Self.folder()
        defer { try? FileManager.default.removeItem(at: url) }
        let model = FilingLogModel(
            history: try Self.makeHistory(url, count: 250), loadProfiles: { [Self.home, Self.work] },
            reveal: { _ in true })
        model.reload()
        model.entryAppeared(model.entries[99])

        model.setSearch("SCAN 24")
        #expect(model.search == "SCAN 24")
        #expect(model.entries.map(\.oldName) == ["scan 249.pdf", "scan 248.pdf", "scan 247.pdf", "scan 246.pdf",
            "scan 245.pdf", "scan 244.pdf", "scan 243.pdf", "scan 242.pdf", "scan 241.pdf", "scan 240.pdf",
            "scan 24.pdf"])
        #expect(!model.hasMore)

        model.setProfile(Self.work.id)
        #expect(model.profileID == Self.work.id)
        #expect(model.entries.map(\.oldName) == ["scan 249.pdf", "scan 247.pdf", "scan 245.pdf", "scan 243.pdf",
            "scan 241.pdf"])

        model.setSearch("")
        #expect(model.entries.count == 100)
        #expect(model.entries.allSatisfy { $0.profileID == Self.work.id })
        model.setProfile(nil)
        #expect(model.entries.first?.oldName == "scan 249.pdf")
        #expect(model.entries[1].oldName == "scan 248.pdf")
    }

    @Test func showInFinderRevealsThePdfOrSaysItIsGone() throws {
        let url = try Self.folder()
        defer { try? FileManager.default.removeItem(at: url) }
        let revealed = Revealed()
        let model = FilingLogModel(
            history: try Self.makeHistory(url, count: 2), loadProfiles: { [] },
            reveal: { entry in
                revealed.paths.append(entry.path)
                return entry.oldName == "scan 1.pdf"
            })
        model.reload()

        model.showInFinder(model.entries[0])
        #expect(model.message == nil)
        model.showInFinder(model.entries[1])
        #expect(model.message == FilingLogModel.missingMessage)
        #expect(revealed.paths == ["/nowhere/statement 1.pdf", "/nowhere/statement 0.pdf"])
    }

    @Test func noHistoryShowsNoEntries() {
        let model = FilingLogModel(history: nil, loadProfiles: { [Self.home] }, reveal: { _ in true })

        model.reload()
        model.setSearch("a")

        #expect(model.entries.isEmpty)
        #expect(!model.hasMore)
        #expect(model.profiles == [Self.home])
    }
}
