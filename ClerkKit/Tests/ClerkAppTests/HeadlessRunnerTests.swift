import ClerkApp
import ClerkStorage
import Foundation
import Testing

/// The output lines of one command, kept in order.
private final class Lines: @unchecked Sendable {
    private let lock = NSLock()
    private var kept: [String] = []
    var all: [String] { lock.withLock { kept } }
    func add(_ line: String) { lock.withLock { kept.append(line) } }
    var output: HeadlessOutput { HeadlessOutput(line: add, problem: { self.add("! " + $0) }) }
}

@Suite struct HeadlessRunnerTests {
    private static func container() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("HeadlessRunnerTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func aCheckWithNoWatchedProfileFilesNothing() async throws {
        let url = try Self.container()
        let lines = Lines()
        let code = await HeadlessRunner.run(.scheduledCheck, containerURL: url, output: lines.output)
        #expect(code == 0)
        #expect(lines.all == ["Skipped: no profile watches its folder."])
    }

    @Test func aCheckWhileAnotherRunHoldsTheLockFilesNothing() async throws {
        let url = try Self.container()
        let lock = RunLock(containerURL: url)
        _ = try lock.acquire(holder: "app")
        defer { lock.release() }
        let lines = Lines()
        let code = await HeadlessRunner.run(.scheduledCheck, containerURL: url, output: lines.output)
        #expect(code == 0)
        #expect(lines.all == ["Skipped: app is filing."])
    }

    @Test func aCheckWhileTheAppIsOpenAndOffFilesNothing() async throws {
        let url = try Self.container()
        try SharedState(containerURL: url).appOpened(processID: getpid())
        let lines = Lines()
        let code = await HeadlessRunner.run(.scheduledCheck, containerURL: url, output: lines.output)
        #expect(code == 0)
        #expect(lines.all == ["Skipped: the app is open and processing is off."])
    }

    @Test func statusShowsTheStateAndTheLock() async throws {
        let url = try Self.container()
        let lines = Lines()
        let code = await HeadlessRunner.run(.status, containerURL: url, output: lines.output)
        #expect(code == 0)
        #expect(lines.all == [
            "App: closed. Processing: off.", "Run lock: free.", "No profile is enabled.", "Last run: none.",
        ])
    }

    @Test func aRunOfAProfileThatIsNotThereIsWrongUse() async throws {
        let url = try Self.container()
        let lines = Lines()
        let code = await HeadlessRunner.run(.run(profile: "Nobody"), containerURL: url, output: lines.output)
        #expect(code == 1)
        #expect(lines.all == ["! clerk: no enabled profile is named \"Nobody\"."])
    }
}
