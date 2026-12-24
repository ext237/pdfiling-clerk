import Foundation

/// Page-text operations for the archive index.
extension ArchiveIndex {
    /// Replaces the page text of the entry at `path`: one string for each page, in page order.
    /// `nil` removes the text and sets `textRead` to false; a list sets it to true.
    public func setPageTexts(_ texts: [String]?, profileID: UUID, path: String) throws {
        guard let id = try entryID(profileID: profileID, path: path) else {
            return
        }

        try database.transaction {
            try database.run("DELETE FROM page_text WHERE rowid BETWEEN ? AND ?", Self.pageRows(of: id))
            if let texts {
                for (page, text) in texts.prefix(Int(Self.maxPages)).enumerated() {
                    let number = Int64(page + 1)
                    try database.run(
                        "INSERT INTO page_text (rowid, text, entry_id, page) VALUES (?, ?, ?, ?)",
                        [.integer(Self.pageRow(of: id, page: number)), .text(text), .integer(id), .integer(number)]
                    )
                }
                try database.run("UPDATE entry SET text_read = 1 WHERE id = ?", [.integer(id)])
            } else {
                try database.run("UPDATE entry SET text_read = 0 WHERE id = ?", [.integer(id)])
            }
        }
    }

    /// Returns the page text of the entry at `path`, in page order.
    public func pageTexts(profileID: UUID, path: String) throws -> [String] {
        guard let id = try entryID(profileID: profileID, path: path) else {
            return []
        }

        let rows = try database.query(
            "SELECT text FROM page_text WHERE rowid BETWEEN ? AND ? ORDER BY rowid",
            Self.pageRows(of: id)
        )
        return rows.map { row in
            if case let .text(text) = row[0] {
                return text
            }
            return ""
        }
    }
}
