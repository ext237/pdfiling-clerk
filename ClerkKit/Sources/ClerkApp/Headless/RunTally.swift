import ClerkEngine
import ClerkModel
import Foundation

/// Counts the outcomes of one command-line run, and prints a line for each PDF. CLERK-011-R15, R25.
final class RunTally: @unchecked Sendable {
    private let lock = NSLock()
    private let start: Date
    private var counts: [FilingOutcome: Int] = [:]
    private var kept = 0
    private var current: String?

    init(start: Date) {
        self.start = start
    }

    /// Notes `event`, and prints its line. The line holds names and outcomes, never document text.
    func note(_ event: RunEvent, output: HeadlessOutput) {
        switch event {
        case .processing(let fileName, _):
            lock.withLock { current = fileName }
        case .moved(let result, let profileName):
            let oldName = lock.withLock {
                counts[result.decision.outcome, default: 0] += 1
                return current ?? result.destination.lastPathComponent
            }
            let place = result.destination.deletingLastPathComponent().lastPathComponent
            let target = "\(place)/\(result.destination.lastPathComponent)"
            let note = result.decision.outcome == .filed ? "" : " (\(Self.words(result.decision.outcome)))"
            output.line("\(profileName): \(oldName) → \(target)\(note)")
        case .keptInPlace(let fileName, let reason):
            lock.withLock { kept += 1 }
            output.line("Kept in place: \(fileName). \(reason)")
        case .newCategory(let name, let profileName):
            output.line("\(profileName): new folder \(name)")
        case .idle:
            break
        }
    }

    /// The summary line: the start time and the count of each outcome.
    func summary(end: Date) -> String {
        let (byOutcome, keptCount) = lock.withLock { (counts, kept) }
        var parts = FilingOutcome.allOrdered.compactMap { outcome -> String? in
            guard let count = byOutcome[outcome], count > 0 else { return nil }
            return "\(count) \(Self.words(outcome))"
        }
        if keptCount > 0 {
            parts.append("\(keptCount) kept in place")
        }
        let when = start.formatted(.iso8601)
        let seconds = Int(end.timeIntervalSince(start).rounded())
        let counted = parts.isEmpty ? "no PDF to file" : parts.joined(separator: ", ")
        return "Run of \(when): \(counted), in \(seconds) s."
    }

    /// The message of a run that stopped for `cause`, or nil when it ended normally.
    static func problem(for cause: StopCause) -> String? {
        switch cause {
        case .finished, .paused:
            return nil
        case .noProfileEnabled:
            return "clerk: no profile is enabled. Turn on a profile in Settings."
        case .lockHeld(let holder):
            return "clerk: \(holder?.holder ?? "another run") holds the run lock. Try again when it stops."
        case .logUnwritable(let name):
            return "clerk: the log of \(name) cannot be written."
        case .modelNotAvailable(let model):
            return model.isEmpty ? "clerk: a profile has no model. Choose one in Settings." : "clerk: \(model) is not available."
        case .diskFull:
            return "clerk: the disk is full."
        }
    }

    private static func words(_ outcome: FilingOutcome) -> String {
        outcome.rawValue.replacingOccurrences(of: "_", with: " ")
    }
}

extension FilingOutcome {
    /// The outcomes in the order of a summary.
    static let allOrdered: [FilingOutcome] = [.filed, .needsReview, .passwordProtected, .possibleDuplicate, .error, .undone]
}
