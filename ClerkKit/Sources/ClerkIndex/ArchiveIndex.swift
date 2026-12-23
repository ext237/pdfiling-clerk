import Foundation

/// The archive index of each profile, in `index.sqlite` in the App Group container. CLERK-005-R01, R07.
public final class ArchiveIndex: @unchecked Sendable {
    /// The file name of the database in the container.
    public static let fileName = "index.sqlite"

    /// The connection.
    let database: SQLiteDatabase
    /// True when the database was missing or damaged, and is new and empty. Then the index needs a rebuild. CLERK-005-R07.
    public let wasCreated: Bool

    private static let schema = """
        CREATE TABLE IF NOT EXISTS entry (
            id INTEGER PRIMARY KEY,
            profile_id TEXT NOT NULL,
            archive_path TEXT NOT NULL,
            byte_size INTEGER NOT NULL,
            modified_at REAL NOT NULL,
            current_fingerprint TEXT NOT NULL,
            original_fingerprint TEXT,
            original_byte_size INTEGER,
            page_count INTEGER NOT NULL,
            keywords TEXT NOT NULL,
            tags_written INTEGER NOT NULL,
            filing_data TEXT,
            text_read INTEGER NOT NULL DEFAULT 0,
            UNIQUE (profile_id, archive_path)
        );
        CREATE INDEX IF NOT EXISTS entry_size ON entry (profile_id, byte_size);
        CREATE INDEX IF NOT EXISTS entry_original_size ON entry (profile_id, original_byte_size);
        CREATE VIRTUAL TABLE IF NOT EXISTS page_text USING fts5 (text, entry_id UNINDEXED, page UNINDEXED);
        """

    private static let columnList = "profile_id, archive_path, byte_size, modified_at, current_fingerprint, original_fingerprint, original_byte_size, page_count, keywords, tags_written, filing_data, text_read"

    /// Opens the index at `url`. A missing file, or a file that fails the check, is made new.
    public init(url: URL) throws {
        let existed = FileManager.default.fileExists(atPath: url.path)
        
        func open(_ url: URL) throws -> SQLiteDatabase {
            let database = try SQLiteDatabase(url: url)
            let rows = try database.query("PRAGMA quick_check")
            if rows.isEmpty || rows[0] != [.text("ok")] {
                throw SQLiteError(code: 11, message: "The index is damaged.")
            }
            try database.execute(Self.schema)
            return database
        }
        
        do {
            database = try open(url)
            wasCreated = !existed
        } catch {
            // Remove any partial files and try again
            try? FileManager.default.removeItem(atPath: url.path)
            try? FileManager.default.removeItem(atPath: url.path + "-wal")
            try? FileManager.default.removeItem(atPath: url.path + "-shm")
            try? FileManager.default.removeItem(atPath: url.path + "-journal")
            
            database = try open(url)
            wasCreated = true
        }
    }

    /// Adds the entry, or replaces the entry with the same profile and path. It does not change the page text or `textRead`.
    public func upsert(_ entry: IndexEntry) throws {
        let keywordsData = try JSONEncoder().encode(entry.keywords)
        let filingDataText = entry.filingData.map { try? JSONEncoder().encode($0) } ?? nil
        let filingDataString = filingDataText.flatMap { String(data: $0, encoding: .utf8) }
        
        try database.run(
            """
            INSERT INTO entry (\(Self.columnList)) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT (profile_id, archive_path) DO UPDATE SET
                byte_size = excluded.byte_size,
                modified_at = excluded.modified_at,
                current_fingerprint = excluded.current_fingerprint,
                original_fingerprint = excluded.original_fingerprint,
                original_byte_size = excluded.original_byte_size,
                page_count = excluded.page_count,
                keywords = excluded.keywords,
                tags_written = excluded.tags_written,
                filing_data = excluded.filing_data
            """,
            [
                .text(entry.profileID.uuidString),
                .text(entry.archivePath),
                .integer(entry.byteSize),
                .real(entry.modifiedAt),
                .text(entry.currentFingerprint),
                entry.originalFingerprint.map { .text($0) } ?? .null,
                entry.originalByteSize.map { .integer($0) } ?? .null,
                .integer(Int64(entry.pageCount)),
                .text(String(decoding: keywordsData, as: UTF8.self)),
                .integer(entry.tagsWritten ? 1 : 0),
                filingDataString.map { .text($0) } ?? .null,
                .integer(entry.textRead ? 1 : 0)
            ]
        )
    }

    /// The entry of the profile at `path`, or nil.
    public func entry(profileID: UUID, path: String) throws -> IndexEntry? {
        let rows = try database.query(
            "SELECT \(Self.columnList) FROM entry WHERE profile_id = ? AND archive_path = ?",
            [.text(profileID.uuidString), .text(path)]
        )
        
        return rows.compactMap { Self.entry(from: $0) }.first
    }

    /// Each entry of the profile, the oldest first.
    public func entries(profileID: UUID) throws -> [IndexEntry] {
        let rows = try database.query(
            "SELECT \(Self.columnList) FROM entry WHERE profile_id = ? ORDER BY id",
            [.text(profileID.uuidString)]
        )
        
        return rows.compactMap { Self.entry(from: $0) }
    }

    /// Each entry of the profile whose byte size or original byte size is `byteSize`, the oldest first. CLERK-005-R18.
    public func entries(profileID: UUID, byteSize: Int64) throws -> [IndexEntry] {
        let rows = try database.query(
            "SELECT \(Self.columnList) FROM entry WHERE profile_id = ? AND (byte_size = ? OR original_byte_size = ?) ORDER BY id",
            [.text(profileID.uuidString), .integer(byteSize), .integer(byteSize)]
        )
        
        return rows.compactMap { Self.entry(from: $0) }
    }

    /// Each entry of the profile whose page text was not read, the oldest first.
    public func entriesWithoutText(profileID: UUID) throws -> [IndexEntry] {
        let rows = try database.query(
            "SELECT \(Self.columnList) FROM entry WHERE profile_id = ? AND text_read = 0 ORDER BY id",
            [.text(profileID.uuidString)]
        )
        
        return rows.compactMap { Self.entry(from: $0) }
    }

    /// Changes the path of an entry, and keeps all of its data. CLERK-005-R05.
    public func move(profileID: UUID, from oldPath: String, to newPath: String) throws {
        try database.run(
            "UPDATE entry SET archive_path = ? WHERE profile_id = ? AND archive_path = ?",
            [.text(newPath), .text(profileID.uuidString), .text(oldPath)]
        )
    }

    /// Removes the entry at `path` with its page text. CLERK-005-R23.
    public func remove(profileID: UUID, path: String) throws {
        guard let id = try entryID(profileID: profileID, path: path) else {
            return
        }
        
        try database.transaction {
            try database.run("DELETE FROM page_text WHERE entry_id = ?", [.integer(id)])
            try database.run("DELETE FROM entry WHERE id = ?", [.integer(id)])
        }
    }

    /// Replaces the page text of the entry at `path`: one string for each page, in page order.
    /// `nil` removes the text and sets `textRead` to false; a list sets it to true.
    public func setPageTexts(_ texts: [String]?, profileID: UUID, path: String) throws {
        guard let id = try entryID(profileID: profileID, path: path) else {
            return
        }
        
        try database.transaction {
            try database.run("DELETE FROM page_text WHERE entry_id = ?", [.integer(id)])
            
            if let texts {
                for (page, text) in texts.enumerated() {
                    try database.run(
                        "INSERT INTO page_text (text, entry_id, page) VALUES (?, ?, ?)",
                        [.text(text), .integer(id), .integer(Int64(page + 1))]
                    )
                }
                try database.run("UPDATE entry SET text_read = 1 WHERE id = ?", [.integer(id)])
            } else {
                try database.run("UPDATE entry SET text_read = 0 WHERE id = ?", [.integer(id)])
            }
        }
    }

    /// The page text of the entry at `path`, in page order.
    public func pageTexts(profileID: UUID, path: String) throws -> [String] {
        guard let id = try entryID(profileID: profileID, path: path) else {
            return []
        }
        
        let rows = try database.query(
            "SELECT text FROM page_text WHERE entry_id = ? ORDER BY page",
            [.integer(id)]
        )
        
        return rows.map { row in
            if case let .text(text) = row[0] {
                return text
            }
            return ""
        }
    }

    private static func entry(from row: [SQLiteValue]) -> IndexEntry? {
        guard row.count >= 12 else {
            return nil
        }
        
        // Extract values from the row
        let profileID = UUID(uuidString: row[0].asText() ?? "")
        let archivePath = row[1].asText() ?? ""
        let byteSize = row[2].asInteger() ?? 0
        let modifiedAt = row[3].asReal() ?? 0.0
        let currentFingerprint = row[4].asText() ?? ""
        let originalFingerprint = row[5].asText()
        let originalByteSize = row[6].asInteger()
        let pageCount = Int(row[7].asInteger() ?? 0)
        let keywordsString = row[8].asText() ?? "[]"
        let tagsWritten = (row[9].asInteger() ?? 0) != 0
        let filingDataString = row[10].asText()
        let textRead = (row[11].asInteger() ?? 0) != 0
        
        // Decode keywords
        let keywords: [String]
        if let data = keywordsString.data(using: .utf8) {
            do {
                keywords = try JSONDecoder().decode([String].self, from: data)
            } catch {
                keywords = []
            }
        } else {
            keywords = []
        }
        
        // Decode filing data
        let filingData: FilingData?
        if let data = filingDataString?.data(using: .utf8) {
            do {
                filingData = try JSONDecoder().decode(FilingData.self, from: data)
            } catch {
                filingData = nil
            }
        } else {
            filingData = nil
        }
        
        return IndexEntry(
            profileID: profileID ?? UUID(),
            archivePath: archivePath,
            byteSize: byteSize,
            modifiedAt: modifiedAt,
            currentFingerprint: currentFingerprint,
            originalFingerprint: originalFingerprint,
            originalByteSize: originalByteSize,
            pageCount: pageCount,
            keywords: keywords,
            tagsWritten: tagsWritten,
            filingData: filingData,
            textRead: textRead
        )
    }
    
    private func entryID(profileID: UUID, path: String) throws -> Int64? {
        let rows = try database.query(
            "SELECT id FROM entry WHERE profile_id = ? AND archive_path = ?",
            [.text(profileID.uuidString), .text(path)]
        )
        
        return rows.first?.first?.asInteger()
    }
}

private extension SQLiteValue {
    func asText() -> String? {
        if case let .text(text) = self {
            return text
        }
        return nil
    }
    
    func asInteger() -> Int64? {
        if case let .integer(int) = self {
            return int
        }
        return nil
    }
    
    func asReal() -> Double? {
        if case let .real(double) = self {
            return double
        }
        return nil
    }
}
