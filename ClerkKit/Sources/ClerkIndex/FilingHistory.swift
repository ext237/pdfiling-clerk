import ClerkModel
import Foundation

/// One PDF that a run moved. CLERK-009-R31.
public struct HistoryEntry: Equatable, Identifiable, Sendable {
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
    /// What sorted the PDF: the model name, `Rule: ` and the rule's issuer and type, or empty when nothing did.
    public var filedBy: String

    /// The row ID, for lists.
    public var id: Int64 { entryID }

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
        reason: String,
        filedBy: String = ""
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
        self.filedBy = filedBy
    }
}

/// The filing history in `history.sqlite` in the App Group container. CLERK-009-R31, R33, R34.
public final class FilingHistory: @unchecked Sendable {
    /// The file name of the database in the container.
    public static let fileName = "history.sqlite"

    /// The connection.
    let database: SQLiteDatabase

    private static let schema = """
        CREATE TABLE IF NOT EXISTS history (
            id INTEGER PRIMARY KEY,
            time REAL NOT NULL,
            profile_id TEXT NOT NULL,
            profile_name TEXT NOT NULL,
            old_name TEXT NOT NULL,
            new_location TEXT NOT NULL,
            path TEXT NOT NULL,
            outcome TEXT NOT NULL,
            reason TEXT NOT NULL,
            filed_by TEXT NOT NULL DEFAULT ''
        );
        CREATE INDEX IF NOT EXISTS history_profile ON history (profile_id, id);
        """

    /// Opens the history at `url`. A missing file is made; a file that fails the check is made new.
    public init(url: URL) throws {
        let existed = FileManager.default.fileExists(atPath: url.path)

        /// Opens and validates a history database.
        func open(_ url: URL) throws -> SQLiteDatabase {
            let database = try SQLiteDatabase(url: url)
            let rows = try database.query("PRAGMA quick_check")
            if rows.isEmpty || rows[0] != [.text("ok")] {
                throw SQLiteError(code: 11, message: "The history is damaged.")
            }
            try database.execute(Self.schema)
            try FilingHistory.addFiledByColumn(to: database)
            return database
        }

        do {
            database = try open(url)
        } catch let error as SQLiteError where error.meansDamaged {
            // Only a damaged file is made new: a busy file is kept, and the error goes to the caller.
            try? FileManager.default.removeItem(atPath: url.path)
            try? FileManager.default.removeItem(atPath: url.path + "-wal")
            try? FileManager.default.removeItem(atPath: url.path + "-shm")
            try? FileManager.default.removeItem(atPath: url.path + "-journal")

            database = try open(url)
        }
    }

    /// A history made before the Filed by column gets it, empty for the old entries.
    private static func addFiledByColumn(to database: SQLiteDatabase) throws {
        let columns = try database.query("PRAGMA table_info(history)")
        guard !columns.contains(where: { $0.count > 1 && $0[1] == .text("filed_by") }) else {
            return
        }
        do {
            try database.execute("ALTER TABLE history ADD COLUMN filed_by TEXT NOT NULL DEFAULT ''")
        } catch {
            // Another process may have added the column since the check.
            let again = try database.query("PRAGMA table_info(history)")
            guard again.contains(where: { $0.count > 1 && $0[1] == .text("filed_by") }) else {
                throw error
            }
        }
    }

    /// Stores `entry`, and returns its new ID.
    @discardableResult
    public func add(_ entry: HistoryEntry) throws -> Int64 {
        try database.run(
            """
            INSERT INTO history (time, profile_id, profile_name, old_name, new_location, path, outcome, reason, filed_by)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            [
                .real(entry.time),
                .text(entry.profileID.uuidString),
                .text(entry.profileName),
                .text(entry.oldName),
                .text(entry.newLocation),
                .text(entry.path),
                .text(entry.outcome.rawValue),
                .text(entry.reason),
                .text(entry.filedBy)
            ]
        )

        let rows = try database.query("SELECT last_insert_rowid()")
        return rows[0][0].asInteger() ?? 0
    }

    /// Runs `body` in one transaction, so that many adds are fast.
    public func transaction(_ body: () throws -> Void) throws {
        try database.transaction(body)
    }

    /// Up to `limit` entries, newest first, older than the entry `before` (nil for the first page).
    /// `profileID` nil means each profile. `search` matches the old name or the new location, ignoring case;
    /// an empty `search` matches each entry.
}

// MARK: - SQLiteValue extensions for extracting values
extension SQLiteValue {
    /// Returns the integer value, if present.
    func asInteger() -> Int64? {
        if case let .integer(int) = self {
            return int
        }
        return nil
    }

    /// Returns the real value, if present.
    func asReal() -> Double? {
        if case let .real(double) = self {
            return double
        }
        return nil
    }

    /// Returns the text value, if present.
    func asText() -> String? {
        if case let .text(text) = self {
            return text
        }
        return nil
    }
}
