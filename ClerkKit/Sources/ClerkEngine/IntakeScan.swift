import Foundation

/// The folders of one enabled profile, for a scan.
public struct ScanProfile: Equatable, Sendable {
    /// The profile.
    public let profileID: UUID
    /// The top ingest folder.
    public let ingestFolder: URL
    /// The archive root. It can be the same folder as `ingestFolder`.
    public let archiveRoot: URL

    /// Makes a scan profile.
    public init(profileID: UUID, ingestFolder: URL, archiveRoot: URL) {
        self.profileID = profileID
        self.ingestFolder = ingestFolder
        self.archiveRoot = archiveRoot
    }
}

/// One PDF that waits in the queue.
public struct QueuedPDF: Equatable, Sendable {
    /// The profile that processes the PDF.
    public let profileID: UUID
    /// The PDF.
    public let url: URL
    /// The modification time of the PDF.
    public let modified: Date

    /// Makes a queued PDF.
    public init(profileID: UUID, url: URL, modified: Date) {
        self.profileID = profileID
        self.url = url
        self.modified = modified
    }
}

/// Finds the PDFs to process. CLERK-004-R01, R02, R05, R06, R08, R10, R11, R37.
public enum IntakeScan {

    /// The reserved folders of an ingest folder. A scan never enters them.
    public static let reservedFolderNames = ["Possible Duplicates", "password-protected", "needs-review"]

    /// A PDF whose modification time is newer than this many seconds is still being copied.
    public static let settleSeconds: TimeInterval = 3

    /// Returns the PDFs of one profile, in no order. A scan does not enter a folder in `skipFolders`.
    public static func files(of profile: ScanProfile, skipFolders: [URL]) -> [QueuedPDF] {
        []
    }

    /// Returns the queue of all `profiles`: one entry for each PDF, oldest first.
    /// `skipPaths` holds the paths with a hold or an open issue.
    public static func scan(_ profiles: [ScanProfile], skipPaths: Set<String>, now: Date) -> [QueuedPDF] {
        []
    }
}
