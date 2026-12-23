import ClerkModel
import Foundation

/// One PDF that a run moved. CLERK-009-R31.
public struct HistoryEntry: Equatable, Sendable {
    /// The row ID: 0 before the entry is stored. A newer entry has a larger ID.
    public var entryID: Int64
    /// When the PDF was moved, in seconds since 1970.
    public var time: Double
    /// The profile.
    public var profileID: UUID
    /// The name of the profile at that time.
    public var profileName: String
    /// The filename in the ingest folder.
    public var oldName: String
    /// The folder and filename, such as `Banks/2021-03-31 - Citizens Bank - Statement.pdf` or `needs-review/scan.pdf`.
    public var newLocation: String
    /// The full path of the moved PDF, for Show in Finder.
    public var path: String
    /// The outcome.
    public var outcome: FilingOutcome
    /// The reason of the log.
    public var reason: String

    /// Makes an entry.
    public init(
        entryID: Int64 = 0,
        time: Double,
        profileID: UUID,
        profileName: String,
        oldName: String,
        newLocation: String,
        path: String,
        outcome: FilingOutcome,
        reason: String
    ) {
        self.entryID = entryID
        self.time = time
        self.profileID = profileID
        self.profileName = profileName
        self.oldName = oldName
        self.newLocation = newLocation
        self.path = path
        self.outcome = outcome
        self.reason = reason
    }
}

/// The filing history in `history.sqlite` in the App Group container. CLERK-009-R31, R33, R34.
public final class FilingHistory: @unchecked Sendable {
    /// The file name of the database in the container.
    public static let fileName = "history.sqlite"

    /// The connection.
    let database: SQLiteDatabase

    /// Opens the history at `url`. A missing file is made; a file that fails the check is made new.
    public init(url: URL) throws {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// Stores `entry`, and returns its new ID.
    @discardableResult
    public func add(_ entry: HistoryEntry) throws -> Int64 {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// Runs `body` in one transaction, so that many adds are fast.
    public func transaction(_ body: () throws -> Void) throws {
        try database.transaction(body)
    }

    /// Up to `limit` entries, newest first, older than the entry `before` (nil for the first page).
    /// `profileID` nil means each profile. `search` matches the old name or the new location, ignoring case;
    /// an empty `search` matches each entry.
    public func page(profileID: UUID?, search: String, before: Int64?, limit: Int) throws -> [HistoryEntry] {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }
}
