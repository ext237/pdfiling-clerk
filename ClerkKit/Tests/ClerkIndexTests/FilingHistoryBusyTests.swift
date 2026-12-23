// needs: swift
// run: swift test --package-path ClerkKit --filter FilingHistoryBusyTests
//
// A history that another connection is writing is kept, not made new.

import ClerkIndex
import ClerkModel
import Foundation
import Testing

@Suite struct FilingHistoryBusyTests {

    @Test func openingWhileAnotherConnectionWritesKeepsTheEntries() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("HistoryBusy-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent(FilingHistory.fileName)
        let writer = try FilingHistory(url: url)
        let entry = HistoryEntry(
            time: 1, profileID: UUID(), profileName: "Home", oldName: "scan.pdf", newLocation: "Banks/a.pdf",
            path: "/a.pdf", outcome: .filed, reason: "A statement.")
        try writer.add(entry)

        var reader: FilingHistory?
        try writer.transaction {
            try writer.add(entry)
            reader = try FilingHistory(url: url)
        }

        let found = try reader?.page(profileID: nil, search: "", before: nil, limit: 10) ?? []
        #expect(found.count == 2)
    }

    @Test func aBusyErrorIsNotDamage() {
        #expect(SQLiteError(code: 5, message: "busy").meansDamaged == false)
        #expect(SQLiteError(code: 11, message: "corrupt").meansDamaged)
        #expect(SQLiteError(code: 26, message: "not a database").meansDamaged)
    }
}
