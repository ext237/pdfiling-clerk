import ClerkEngine
import ClerkModel
import Foundation

/// A file of the current run that needs attention. CLERK-006-R08.
public struct AttentionFile: Equatable, Sendable {
    /// The filename.
    public let fileName: String
    /// Why it needs attention.
    public let reason: String

    public init(fileName: String, reason: String) {
        self.fileName = fileName
        self.reason = reason
    }
}

/// What the main window shows about the current run. CLERK-006-R06, R07, R08, R20, R21.
public struct RunStatus: Equatable, Sendable {
    /// The file that the run processes, or nil.
    public var currentFile: String?
    /// The profile of `currentFile`, or nil.
    public var currentProfile: String?
    /// The PDFs that the run finished: filed, moved to a reserved folder, or kept in place.
    public var processed = 0
    /// The PDFs that went to a category folder.
    public var filed = 0
    /// The PDFs that went to the possible-duplicates folder.
    public var duplicates = 0
    /// The PDFs that went to another reserved folder or stayed in the ingest folder.
    public var needAttention = 0
    /// The PDFs that wait in the queue.
    public var waiting = 0
    /// The files that need attention, in order.
    public var attentionFiles: [AttentionFile] = []
    /// The banner text, or nil when there is no banner.
    public var banner: String?

    public init() {}

    /// Starts a run with `waiting` PDFs in the queue.
    public mutating func start(waiting: Int) {
        self = RunStatus()
        self.waiting = waiting
    }

    /// Applies one event of the run.
    public mutating func apply(_ event: RunEvent) {
        switch event {
        case .processing(let fileName, let profileName):
            currentFile = fileName
            currentProfile = profileName
            
        case .moved(let result, _):
            processed += 1
            waiting = max(0, waiting - 1)
            
            if result.decision.outcome == .filed {
                filed += 1
            } else if result.decision.outcome == .possibleDuplicate {
                duplicates += 1
            } else {
                needAttention += 1
                attentionFiles.append(AttentionFile(fileName: result.destination.lastPathComponent, reason: result.decision.reason))
            }
            
        case .keptInPlace(let fileName, let reason):
            processed += 1
            waiting = max(0, waiting - 1)
            needAttention += 1
            attentionFiles.append(AttentionFile(fileName: fileName, reason: reason))
            
        case .newCategory:
            // The new folder is saved to the profile's folder list; the main window does not show it.
            break

        case .idle:
            currentFile = nil
            currentProfile = nil
            waiting = 0
        }
    }

    /// Ends the run with `cause`.
    public mutating func stop(_ cause: StopCause) {
        currentFile = nil
        currentProfile = nil
        banner = Self.bannerText(for: cause)
    }

    /// The banner text of `cause`, or nil when the cause shows no banner. CLERK-006-R20, R25, R26.
    public static func bannerText(for cause: StopCause) -> String? {
        switch cause {
        case .finished, .paused:
            return nil
            
        case .noProfileEnabled:
            return "No profile is enabled. Turn on a profile in Settings."
            
        case .lockHeld:
            return "A command-line run or a scheduled check is filing. Start continues when it ends."
            
        case .logUnwritable(let name):
            return "The log cannot be written in the ingest folder of \(name). Check the folder permissions, then turn Start on."
            
        case .modelNotAvailable(let model):
            if model.isEmpty {
                return "No model is chosen for this profile. Choose a model in Settings, then turn Start on."
            }
            return "\(model) is not available. Check that it runs, then turn Start on."
            
        case .diskFull:
            return "The disk is full. Free some space, then turn Start on."
        }
    }
}
