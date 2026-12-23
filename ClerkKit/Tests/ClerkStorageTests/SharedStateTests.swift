// needs: swift
// run: swift test --package-path ClerkKit --filter SharedStateTests
//
// Acceptance tests of CLERK-006-T01. Protected: the developer does not change this file.
// Covers CLERK-006-R01, CLERK-006-R09. Each test uses a new temporary folder as the container.

import ClerkStorage
import Foundation
import Testing

@Suite struct SharedStateTests {

    private static func container() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("SharedStateTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func missingOrDamagedFileGivesInitialValues() throws {
        let folder = try Self.container()
        defer { try? FileManager.default.removeItem(at: folder) }
        let shared = SharedState(containerURL: folder)

        #expect(shared.read() == .initial)
        try Data("not json".utf8).write(to: shared.fileURL)
        #expect(shared.read() == .initial)
    }

    @Test func valuesRoundTripWithTheirKeys() throws {
        let folder = try Self.container()
        defer { try? FileManager.default.removeItem(at: folder) }
        let shared = SharedState(containerURL: folder)
        let values = SharedStateValues(state: .pausing, appRunning: true, appProcessID: 42, lastSummary: "3 filed")

        try shared.write(values)

        #expect(shared.read() == values)
        let text = try String(contentsOf: shared.fileURL, encoding: .utf8)
        #expect(text.contains("\"app_running\""))
        #expect(text.contains("\"app_process_id\""))
        #expect(text.contains("\"pausing\""))
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == [SharedState.fileName])
    }

    @Test func appOpenAndCloseSetTheState() throws {
        let folder = try Self.container()
        defer { try? FileManager.default.removeItem(at: folder) }
        let shared = SharedState(containerURL: folder)
        try shared.write(SharedStateValues(state: .on, appRunning: false, appProcessID: nil, lastSummary: "2 filed"))

        try shared.appOpened(processID: getpid())
        #expect(shared.read() == SharedStateValues(state: .off, appRunning: true, appProcessID: getpid(), lastSummary: "2 filed"))
        #expect(shared.isAppRunning())

        try shared.appClosed()
        #expect(shared.read() == SharedStateValues(state: .off, appRunning: false, appProcessID: nil, lastSummary: "2 filed"))
        #expect(!shared.isAppRunning())

        try shared.write(SharedStateValues(state: .on, appRunning: true, appProcessID: Int32.max, lastSummary: nil))
        #expect(!shared.isAppRunning())
    }
}
