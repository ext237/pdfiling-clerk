import Foundation

/// The row numbers of the page text. A page of entry `id` is row `id << 20 + page`, so the pages of one PDF
/// are one range of rows. A full-text table finds a row range at once; a filter on `entry_id` reads the whole table.
extension ArchiveIndex {
    /// The bits of the row number that hold the page.
    static let pageBits: Int64 = 20
    /// The most pages of one PDF that keep their text.
    static let maxPages: Int64 = (1 << pageBits) - 1

    /// The row of page `page` (from 1) of entry `id`.
    static func pageRow(of id: Int64, page: Int64) -> Int64 {
        (id << pageBits) + page
    }

    /// The first and last row of the pages of entry `id`, as statement values.
    static func pageRows(of id: Int64) -> [SQLiteValue] {
        [.integer(pageRow(of: id, page: 1)), .integer(pageRow(of: id, page: maxPages))]
    }

    /// An index made before the page rows were numbered gets its rows numbered, once, in one transaction.
    static func numberPageRows(in database: SQLiteDatabase) throws {
        guard let version = try database.query("PRAGMA user_version").first?.first,
              case .integer(let number) = version, number < 1 else {
            return
        }
        try database.transaction {
            try database.execute("""
                CREATE VIRTUAL TABLE page_text_numbered USING fts5 (text, entry_id UNINDEXED, page UNINDEXED);
                INSERT INTO page_text_numbered (rowid, text, entry_id, page)
                    SELECT (entry_id << \(pageBits)) + page, text, entry_id, page FROM page_text;
                DROP TABLE page_text;
                ALTER TABLE page_text_numbered RENAME TO page_text;
                PRAGMA user_version = 1;
                """)
        }
    }
}
