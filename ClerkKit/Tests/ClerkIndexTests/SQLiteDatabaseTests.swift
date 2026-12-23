// needs: swift
// run: swift test --package-path ClerkKit --filter SQLiteDatabaseTests
//
// Acceptance tests of CLERK-005-T01. Protected: the developer does not change this file.

import ClerkIndex
import Foundation
import Testing

@Suite struct SQLiteDatabaseTests {

    @Test func runAndQueryUseBoundValues() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let database = try SQLiteDatabase(url: folder.url.appendingPathComponent("a.sqlite"))
        try database.execute("CREATE TABLE t(a INTEGER, b REAL, c TEXT, d TEXT); CREATE INDEX t_a ON t(a);")

        let quoted = "it's \"quoted\"; DROP TABLE t; --"
        try database.run("INSERT INTO t VALUES (?, ?, ?, ?)", [.integer(7), .real(1.5), .text(quoted), .null])
        try database.run("INSERT INTO t VALUES (?, ?, ?, ?)", [.integer(8), .real(2.25), .text("é"), .text("x")])

        let rows = try database.query("SELECT a, b, c, d FROM t ORDER BY a")
        #expect(rows == [
            [.integer(7), .real(1.5), .text(quoted), .null],
            [.integer(8), .real(2.25), .text("é"), .text("x")],
        ])
        #expect(try database.query("SELECT c FROM t WHERE a = ?", [.integer(8)]) == [[.text("é")]])
        #expect(try database.query("SELECT c FROM t WHERE a = ?", [.integer(9)]).isEmpty)
    }

    @Test func aBadStatementThrowsWithTheMessage() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let database = try SQLiteDatabase(url: folder.url.appendingPathComponent("a.sqlite"))

        do {
            try database.run("SELECT * FROM missing")
            Issue.record("No error.")
        } catch let error as SQLiteError {
            #expect(error.code != 0)
            #expect(error.message.contains("missing"))
        }
        #expect(throws: SQLiteError.self) { try database.execute("NOT SQL") }
        #expect(throws: SQLiteError.self) { try database.query("SELECT ?", []) == [] }
    }

    @Test func aTransactionRollsBackWhenItsBodyThrows() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let database = try SQLiteDatabase(url: folder.url.appendingPathComponent("a.sqlite"))
        try database.execute("CREATE TABLE t(a INTEGER)")

        try database.transaction {
            try database.run("INSERT INTO t VALUES (?)", [.integer(1)])
        }
        struct Stop: Error {}
        #expect(throws: Stop.self) {
            try database.transaction {
                try database.run("INSERT INTO t VALUES (?)", [.integer(2)])
                throw Stop()
            }
        }

        #expect(try database.query("SELECT a FROM t") == [[.integer(1)]])
    }

    @Test func dataSurvivesReopening() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent("a.sqlite")
        do {
            let database = try SQLiteDatabase(url: url)
            try database.execute("CREATE TABLE t(a TEXT)")
            try database.run("INSERT INTO t VALUES (?)", [.text("kept")])
        }

        let again = try SQLiteDatabase(url: url)
        #expect(try again.query("SELECT a FROM t") == [[.text("kept")]])
    }

    @Test func aFileThatIsNotADatabaseThrowsOnFirstUse() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent("a.sqlite")
        try Data(repeating: 0x41, count: 4096).write(to: url)

        #expect(throws: SQLiteError.self) {
            let database = try SQLiteDatabase(url: url)
            _ = try database.query("PRAGMA schema_version")
        }
    }
}

/// A new temporary folder for one test.
struct IndexTestFolder {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClerkIndexTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    func remove() {
        try? FileManager.default.removeItem(at: url)
    }
}
