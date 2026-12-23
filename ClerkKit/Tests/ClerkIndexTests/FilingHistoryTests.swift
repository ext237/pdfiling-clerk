// needs: swift
// run: swift test --package-path ClerkKit --filter FilingHistoryTests
//
// Acceptance tests of CLERK-009-T01. Protected: the developer does not change this file.
// Covers CLERK-009-R31, R33, R34.

import ClerkIndex
import ClerkModel
import Foundation
import Testing

@Suite struct FilingHistoryTests {

    private static func entry(_ number: Int, profile: UUID, old: String? = nil, location: String? = nil) -> HistoryEntry {
        HistoryEntry(
            time: 1_700_000_000 + Double(number), profileID: profile, profileName: "Home",
            oldName: old ?? "scan \(number).pdf", newLocation: location ?? "Banks/\(number).pdf",
            path: "/Archive/Banks/\(number).pdf", outcome: number.isMultiple(of: 2) ? .filed : .needsReview,
            reason: "Reason \(number).")
    }

    @Test func entriesAreStoredAndListedNewestFirstAPageAtATime() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let history = try FilingHistory(url: folder.url.appendingPathComponent(FilingHistory.fileName))
        let profile = UUID()
        var ids: [Int64] = []
        for number in 1...5 {
            ids.append(try history.add(Self.entry(number, profile: profile)))
        }

        let first = try history.page(profileID: nil, search: "", before: nil, limit: 2)
        #expect(first.map(\.oldName) == ["scan 5.pdf", "scan 4.pdf"])
        var expected = Self.entry(5, profile: profile)
        expected.entryID = ids[4]
        #expect(first.first == expected)

        let second = try history.page(profileID: nil, search: "", before: first.last?.entryID, limit: 2)
        #expect(second.map(\.oldName) == ["scan 3.pdf", "scan 2.pdf"])
        let last = try history.page(profileID: nil, search: "", before: second.last?.entryID, limit: 2)
        #expect(last.map(\.oldName) == ["scan 1.pdf"])
    }

    @Test func theProfileFilterAndTheSearchRunInTheDatabase() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let history = try FilingHistory(url: folder.url.appendingPathComponent(FilingHistory.fileName))
        let home = UUID()
        let work = UUID()
        try history.add(Self.entry(1, profile: home, old: "Water Bill.pdf", location: "Water/2021 - City - Bill.pdf"))
        try history.add(Self.entry(2, profile: work, old: "scan.pdf", location: "Taxes/2020 - IRS - Notice.pdf"))
        try history.add(Self.entry(3, profile: home, old: "100%_done.pdf", location: "Misc/x.pdf"))

        #expect(try history.page(profileID: work, search: "", before: nil, limit: 10).map(\.oldName) == ["scan.pdf"])
        #expect(try history.page(profileID: nil, search: "water", before: nil, limit: 10).map(\.oldName) == ["Water Bill.pdf"])
        #expect(try history.page(profileID: nil, search: "TAXES/", before: nil, limit: 10).map(\.oldName) == ["scan.pdf"])
        #expect(try history.page(profileID: home, search: "taxes", before: nil, limit: 10).isEmpty)
        // `%` and `_` in a search are plain characters.
        #expect(try history.page(profileID: nil, search: "0%_", before: nil, limit: 10).map(\.oldName) == ["100%_done.pdf"])
        #expect(try history.page(profileID: nil, search: "%", before: nil, limit: 10).map(\.oldName) == ["100%_done.pdf"])
    }

    @Test func aPageOf100000EntriesLoadsQuickly() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent(FilingHistory.fileName)
        do {
            let history = try FilingHistory(url: url)
            let profile = UUID()
            try history.transaction {
                for number in 1...100_000 {
                    try history.add(Self.entry(number, profile: profile))
                }
            }
        }
        let history = try FilingHistory(url: url)

        let start = Date()
        let first = try history.page(profileID: nil, search: "", before: nil, limit: 100)
        let next = try history.page(profileID: nil, search: "", before: first.last?.entryID, limit: 100)
        let found = try history.page(profileID: nil, search: "scan 99999", before: nil, limit: 100)
        let seconds = Date().timeIntervalSince(start)

        #expect(first.count == 100)
        #expect(next.first?.oldName == "scan 99900.pdf")
        #expect(found.map(\.oldName) == ["scan 99999.pdf"])
        #expect(seconds < 1.0)
    }

    @Test func theHistorySurvivesReopeningAndADamagedFileIsMadeNew() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent(FilingHistory.fileName)
        do {
            try FilingHistory(url: url).add(Self.entry(1, profile: UUID()))
        }
        #expect(try FilingHistory(url: url).page(profileID: nil, search: "", before: nil, limit: 10).count == 1)

        try Data(repeating: 0x41, count: 4096).write(to: url)
        let fresh = try FilingHistory(url: url)
        #expect(try fresh.page(profileID: nil, search: "", before: nil, limit: 10).isEmpty)
    }
}
