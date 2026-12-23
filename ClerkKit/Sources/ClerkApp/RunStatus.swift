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
    /// The PDFs that went to a reserved folder or stayed in the ingest folder.
    public var needAttention = 0
    /// The PDFs that wait in the queue.
    public var waiting = 0
    /// The category folders that the run created, in order.
    public var newFolders: [String] = []
    /// The files that need attention, in order.
    public var attentionFiles: [AttentionFile] = []
    /// The banner text, or nil when there is no banner.
    public var banner: String?

    public init() {}

    /// Starts a run with `waiting` PDFs in the queue.
    public mutating func start(waiting: Int) {
    }

    /// Applies one event of the run.
    public mutating func apply(_ event: RunEvent) {
    }

    /// Ends the run with `cause`.
    public mutating func stop(_ cause: StopCause) {
    }

    /// The banner text of `cause`, or nil when the cause shows no banner. CLERK-006-R20, R25, R26.
    public static func bannerText(for cause: StopCause) -> String? {
        nil
    }
}
