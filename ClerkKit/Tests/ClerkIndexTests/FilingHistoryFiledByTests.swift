// Covers the Filed by column of the Filing Log history.

import ClerkIndex
import ClerkModel
import Foundation
import Testing

@Suite struct FilingHistoryFiledByTests {

    private static func entry(filedBy: String) -> HistoryEntry {
        HistoryEntry(
            time: 1_700_000_000, profileID: UUID(), profileName: "Home", oldName: "scan.pdf",
            newLocation: "Banks/scan.pdf", path: "/Archive/Banks/scan.pdf", outcome: .filed,
            reason: "Reason.", filedBy: filedBy)
    }

    @Test func filedByIsStoredAndRead() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let history = try FilingHistory(url: folder.url.appendingPathComponent(FilingHistory.fileName))

        try history.add(Self.entry(filedBy: "qwen3:8b"))

        #expect(try history.page(profileID: nil, search: "", before: nil, limit: 5).map(\.filedBy) == ["qwen3:8b"])
    }

    /// A history from before the column keeps its entries, with an empty Filed by.
    @Test func anOlderHistoryGetsTheColumn() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent(FilingHistory.fileName)
        // The old database closes at the end of this scope.
        do {
            let old = try SQLiteDatabase(url: url)
            try old.execute("""
            CREATE TABLE history (id INTEGER PRIMARY KEY, time REAL NOT NULL, profile_id TEXT NOT NULL,
            profile_name TEXT NOT NULL, old_name TEXT NOT NULL, new_location TEXT NOT NULL, path TEXT NOT NULL,
            outcome TEXT NOT NULL, reason TEXT NOT NULL);
            INSERT INTO history (time, profile_id, profile_name, old_name, new_location, path, outcome, reason)
            VALUES (1, '\(UUID().uuidString)', 'Home', 'old.pdf', 'Banks/old.pdf', '/A/Banks/old.pdf', 'filed', 'R.');
            """)
        }

        let history = try FilingHistory(url: url)
        try history.add(Self.entry(filedBy: "Rule: Citizens Bank Statement"))

        let names = try history.page(profileID: nil, search: "", before: nil, limit: 5).map(\.filedBy)
        #expect(names == ["Rule: Citizens Bank Statement", ""])
    }
}
