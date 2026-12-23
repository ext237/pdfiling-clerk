import Foundation

/// The archive index of each profile, in `index.sqlite` in the App Group container. CLERK-005-R01, R07.
public final class ArchiveIndex: @unchecked Sendable {
    /// The file name of the database in the container.
    public static let fileName = "index.sqlite"

    /// The connection.
    let database: SQLiteDatabase
    /// True when the database was missing or damaged, and is new and empty. Then the index needs a rebuild. CLERK-005-R07.
    public let wasCreated: Bool

    /// Opens the index at `url`. A missing file, or a file that fails the check, is made new.
    public init(url: URL) throws {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// Adds the entry, or replaces the entry with the same profile and path. It does not change the page text or `textRead`.
    public func upsert(_ entry: IndexEntry) throws {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// The entry of the profile at `path`, or nil.
    public func entry(profileID: UUID, path: String) throws -> IndexEntry? {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// Each entry of the profile, the oldest first.
    public func entries(profileID: UUID) throws -> [IndexEntry] {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// Each entry of the profile whose byte size or original byte size is `byteSize`, the oldest first. CLERK-005-R18.
    public func entries(profileID: UUID, byteSize: Int64) throws -> [IndexEntry] {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// Each entry of the profile whose page text was not read, the oldest first.
    public func entriesWithoutText(profileID: UUID) throws -> [IndexEntry] {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// Changes the path of an entry, and keeps all of its data. CLERK-005-R05.
    public func move(profileID: UUID, from oldPath: String, to newPath: String) throws {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// Removes the entry at `path` with its page text. CLERK-005-R23.
    public func remove(profileID: UUID, path: String) throws {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// Replaces the page text of the entry at `path`: one string for each page, in page order.
    /// `nil` removes the text and sets `textRead` to false; a list sets it to true.
    public func setPageTexts(_ texts: [String]?, profileID: UUID, path: String) throws {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }

    /// The page text of the entry at `path`, in page order.
    public func pageTexts(profileID: UUID, path: String) throws -> [String] {
        throw SQLiteError(code: -1, message: "Not built yet.")
    }
}
