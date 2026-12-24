import Foundation

extension ArchiveIndex {
    /// Returns entries passing the query's profile and category filters.
    func filteredEntries(_ query: SearchQuery) throws -> [(id: Int64, entry: IndexEntry)] {
        let rows = try database.query("SELECT id, \(Self.columnList) FROM entry")
        var result: [(id: Int64, entry: IndexEntry)] = []
        for row in rows {
            guard case let .integer(id) = row[0], let entry = Self.entry(from: Array(row.dropFirst())) else { continue }
            if !query.profileIDs.isEmpty && !query.profileIDs.contains(entry.profileID) { continue }
            let folder = entry.archivePath.components(separatedBy: "/").first ?? ""
            if !query.categories.isEmpty && !query.categories.contains(folder) { continue }
            result.append((id: id, entry: entry))
        }
        return result
    }

    /// Returns normalized searchable metadata for an entry.
    static func metadataText(_ entry: IndexEntry) -> String {
        var parts = [entry.archivePath] + entry.keywords
        if let data = entry.filingData {
            parts += [data.originalFilename, data.filedFilename, data.entity, data.documentType, data.category, data.documentDate].compactMap { $0 }
        }
        return SearchTerms.fold(parts.joined(separator: " "))
    }

    /// Returns entry IDs whose page text matches a term.
    func entriesWithPageText(_ term: String) throws -> Set<Int64> {
        let rows = try database.query("SELECT DISTINCT entry_id FROM page_text WHERE page_text MATCH ?", [.text(SearchTerms.ftsPhrase(term))])
        return Set(rows.compactMap { row in if case let .integer(id) = row.first { return id }; return nil })
    }

    /// Returns page excerpts matching the supplied terms for an entry.
    func pageMatches(entryID: Int64, terms: [String]) throws -> [PageMatch] {
        guard !terms.isEmpty else { return [] }
        let query = terms.map(SearchTerms.ftsPhrase).joined(separator: " OR ")
        let rows = try database.query("""
            SELECT page, snippet(page_text, 0, '', '', '…', 24) FROM page_text
            WHERE page_text MATCH ? AND rowid BETWEEN ? AND ? ORDER BY rowid
            """, [.text(query)] + Self.pageRows(of: entryID))
        return rows.compactMap { row in
            guard case let .integer(page) = row[0], case let .text(snippet) = row[1] else { return nil }
            return PageMatch(page: Int(page), excerpt: String(snippet.prefix(200)))
        }
    }
}
