import ClerkClassify
import ClerkEngine
import ClerkModel
import ClerkStorage
import Foundation

/// Where the command-line mode writes its text.
public struct HeadlessOutput: Sendable {
    /// Writes to standard output.
    public let line: @Sendable (String) -> Void
    /// Writes to standard error.
    public let problem: @Sendable (String) -> Void

    /// Makes an output.
    public init(line: @escaping @Sendable (String) -> Void, problem: @escaping @Sendable (String) -> Void) {
        self.line = line
        self.problem = problem
    }

    /// Standard output and standard error of the process.
    public static let standard = HeadlessOutput(
        line: { FileHandle.standardOutput.write(Data(($0 + "\n").utf8)) },
        problem: { FileHandle.standardError.write(Data(($0 + "\n").utf8)) })
}

/// Runs the commands of the command-line mode, with the same engine and settings as the app.
/// It reads the settings and never changes them. CLERK-011-R22, R25.
public enum HeadlessRunner {
    /// Runs `command` and gives the exit code.
    public static func run(_ command: ClerkCommand, containerURL: URL, output: HeadlessOutput) async -> Int32 {
        switch command {
        case .run(let profile):
            return await manualRun(profileName: profile, containerURL: containerURL, output: output)
        case .status:
            return await status(containerURL: containerURL, output: output)
        case .checkConnection:
            return await checkConnection(containerURL: containerURL, output: output)
        case .scheduledCheck:
            return await scheduledCheck(containerURL: containerURL, output: output)
        }
    }

    /// The enabled saved profiles, or nil after a message when the settings do not read.
    static func enabledProfiles(containerURL: URL, output: HeadlessOutput) -> [Profile]? {
        do {
            return try SettingsReader(containerURL: containerURL).profiles().filter(\.enabled)
        } catch {
            output.problem("clerk: the settings cannot be read. Open PDFiling Clerk once, then try again.")
            return nil
        }
    }

    /// CLERK-011-R20, R30: files the PDFs of the enabled profiles, or of one profile, until the queue is empty.
    static func manualRun(profileName: String?, containerURL: URL, output: HeadlessOutput) async -> Int32 {
        guard let enabled = enabledProfiles(containerURL: containerURL, output: output) else {
            return ClerkExitCode.folderOrLogFailed
        }
        var chosen = Set(enabled.map(\.profileID))
        if let profileName {
            guard let match = enabled.first(where: { $0.name == profileName }) else {
                output.problem("clerk: no enabled profile is named \"\(profileName)\".")
                return ClerkExitCode.wrongUsage
            }
            chosen = [match.profileID]
        }
        let engine = LiveRunEngine(
            containerURL: containerURL, watch: false, holder: "clerk", readsIdleText: false,
            includes: { [chosen] in chosen.contains($0.profileID) })
        return await file(with: engine, containerURL: containerURL, output: output)
    }

    /// CLERK-011-R09 to R15, R29: the check that the background job starts.
    static func scheduledCheck(containerURL: URL, output: HeadlessOutput) async -> Int32 {
        let shared = SharedState(containerURL: containerURL)
        if let decision = ScheduledCheckGate.beforeProfiles(
            appOpen: shared.isAppRunning(), state: shared.read().state, lockHolder: lockHolder(containerURL)) {
            ScheduledCheckGate.skipLine(decision).map(output.line)
            return ClerkExitCode.success
        }
        guard let enabled = enabledProfiles(containerURL: containerURL, output: output) else {
            return ClerkExitCode.folderOrLogFailed
        }
        let watched = Set(enabled.filter(\.ownSettings.watchInBackground).map(\.profileID))
        let engine = LiveRunEngine(
            containerURL: containerURL, watch: false, holder: "background", readsIdleText: false,
            includes: { watched.contains($0.profileID) },
            keepGoing: { stillWatched(containerURL: containerURL) })
        let waiting = watched.isEmpty ? 0 : await engine.prepare().waiting
        let decision = ScheduledCheckGate.afterScan(watchedProfiles: watched.count, waitingPDFs: waiting)
        guard decision == .file else {
            ScheduledCheckGate.skipLine(decision).map(output.line)
            return ClerkExitCode.success
        }
        return await file(with: engine, containerURL: containerURL, output: output, prepared: true)
    }

    /// CLERK-011-R14: before each PDF, the app is still closed or on, and a profile still watches.
    static func stillWatched(containerURL: URL) -> Bool {
        let shared = SharedState(containerURL: containerURL)
        if shared.isAppRunning(), shared.read().state != .on {
            return false
        }
        let saved = (try? SettingsReader(containerURL: containerURL).profiles()) ?? []
        return saved.contains { $0.enabled && $0.ownSettings.watchInBackground }
    }

    /// The holder of the run lock while a run holds it, else nil.
    static func lockHolder(_ containerURL: URL) -> RunLockHolder? {
        guard RunLock.isHeld(containerURL: containerURL) else {
            return nil
        }
        return RunLock.currentHolder(containerURL: containerURL)
            ?? RunLockHolder(holder: "another run", processID: 0, startedAt: Date())
    }

    /// Prepares and runs `engine`, prints a line for each PDF and the summary, and saves the summary.
    static func file(
        with engine: LiveRunEngine, containerURL: URL, output: HeadlessOutput, prepared: Bool = false
    ) async -> Int32 {
        if !prepared, let banner = await engine.prepare().banner {
            output.problem(banner)
        }
        let tally = RunTally(start: Date())
        let cause = await engine.run { event in tally.note(event, output: output) }
        let summary = tally.summary(end: Date())
        output.line(summary)
        let shared = SharedState(containerURL: containerURL)
        var values = shared.read()
        values.lastSummary = summary
        try? shared.write(values)
        if let message = RunTally.problem(for: cause) {
            output.problem(message)
        }
        return ScheduledCheckGate.exitCode(for: cause)
    }
}
