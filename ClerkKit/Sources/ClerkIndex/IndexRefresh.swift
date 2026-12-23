import Foundation

/// What one refresh changed.
public struct RefreshSummary: Equatable, Sendable {
    /// New entries.
    public var added = 0
    /// Entries with a new path and the same fingerprint.
    public var moved = 0
    /// Entries whose file has a new fingerprint.
    public var changed = 0
    /// Entries whose file is gone.
    public var removed = 0

    /// Makes a summary.
    public init(added: Int = 0, moved: Int = 0, changed: Int = 0, removed: Int = 0) {
        self.added = added
        self.moved = moved
        self.changed = changed
        self.removed = removed
    }
}

/// One PDF in a category folder, as a refresh finds it.
public struct DiskFile: Equatable, Sendable {
    /// The path below the archive root, such as `Banks/a.pdf`.
    public let path: String
    /// The file.
    public let url: URL
    /// The size in bytes.
    public let size: Int64
    /// The modification date, in seconds since 1970.
    public let modified: Double

    /// Makes a disk file.
    public init(path: String, url: URL, size: Int64, modified: Double) {
        self.path = path
        self.url = url
        self.size = size
        self.modified = modified
    }

    /// Reads the size and the modification date of `url`, or nil when they cannot be read.
    public static func read(path: String, url: URL) -> DiskFile? {
        guard let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey]),
              let size = values.fileSize,
              let modified = values.contentModificationDate?.timeIntervalSince1970 else {
            return nil
        }
        return DiskFile(path: path, url: url, size: Int64(size), modified: modified)
    }
}

/// Brings the entries of one archive up to date with the PDFs on disk. CLERK-005-R02, R03, R04, R05, R22, R23, R24.
public enum IndexRefresh {
    /// The folder names that are never category folders.
    public static let reservedFolderNames = ["Possible Duplicates", "password-protected", "needs-review"]

    /// Refreshes the entries of `profileID` from the PDFs in the category folders of `archiveRoot`.
    /// A folder of `skipping`, such as an ingest folder inside the archive root, is not read.
    /// Returns nil, and changes no entry, when the archive root is not a readable folder.
    public static func refresh(
        _ index: ArchiveIndex,
        profileID: UUID,
        archiveRoot: URL,
        skipping: [URL] = []
    ) throws -> RefreshSummary? {
        nil
    }

    /// The PDFs in the category folders of `archiveRoot`: the path below the root, such as `Banks/a.pdf`, and its URL.
    /// Returns nil when the archive root is not a readable folder.
    public static func pdfsOnDisk(archiveRoot: URL, skipping: [URL] = []) -> [String: URL]? {
        nil
    }
}
