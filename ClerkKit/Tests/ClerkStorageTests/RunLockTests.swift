// needs: swift
// run: swift test --package-path ClerkKit --filter RunLockTests
//
// Acceptance tests of CLERK-011-T02. Protected: the developer does not change this file.
// Covers CLERK-011-R16, CLERK-011-R17, CLERK-011-R30. Each test uses a new temporary folder as the container.
// Two RunLock objects open the lock file twice, so they conflict as two processes do.

import ClerkStorage
import Foundation
import Testing

@Suite struct RunLockTests {

    // 2026-12-22T12:00:00Z
    private static let start = Date(timeIntervalSince1970: 1_797_940_800)

    private static func container() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("RunLockTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func secondRunIsRefusedWithTheHolder() throws {
        let folder = try Self.container()
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = RunLock(containerURL: folder)
        let second = RunLock(containerURL: folder)

        #expect(try first.acquire(holder: "app", processID: 111, now: Self.start) == false)

        let holder = RunLockHolder(holder: "app", processID: 111, startedAt: Self.start)
        #expect(throws: RunLockError.held(holder)) {
            try second.acquire(holder: "clerk", processID: 222, now: Self.start)
        }
        #expect(RunLock.currentHolder(containerURL: folder) == holder)
        first.release()
    }

    @Test func releaseFreesTheLock() throws {
        let folder = try Self.container()
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = RunLock(containerURL: folder)
        _ = try first.acquire(holder: "app", processID: 111, now: Self.start)

        first.release()
        first.release()

        #expect(RunLock.currentHolder(containerURL: folder) == nil)
        let second = RunLock(containerURL: folder)
        #expect(try second.acquire(holder: "clerk", processID: 222, now: Self.start) == false)
        #expect(RunLock.currentHolder(containerURL: folder)?.holder == "clerk")
        second.release()

        do {
            let scoped = RunLock(containerURL: folder)
            _ = try scoped.acquire(holder: "background", processID: 333, now: Self.start)
        }
        #expect(try RunLock(containerURL: folder).acquire(holder: "app", processID: 444, now: Self.start) == false)
    }

    @Test func holderFileOfAStoppedRunAsksForRecovery() throws {
        let folder = try Self.container()
        defer { try? FileManager.default.removeItem(at: folder) }
        let stale = #"{"holder":"clerk","process_id":999,"started_at":"2026-12-21T08:00:00Z"}"#
        try Data(stale.utf8).write(to: folder.appendingPathComponent(RunLock.holderFileName))
        let lock = RunLock(containerURL: folder)

        #expect(try lock.acquire(holder: "app", processID: 111, now: Self.start) == true)
        #expect(RunLock.currentHolder(containerURL: folder) == RunLockHolder(holder: "app", processID: 111, startedAt: Self.start))
        lock.release()
    }
}
