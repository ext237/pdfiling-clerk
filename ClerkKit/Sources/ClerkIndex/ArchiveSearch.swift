import Foundation

/// What to search for in the archive index. CLERK-010-R01, R02, R03.
public struct SearchQuery: Equatable, Sendable {
    /// The query text: words, and phrases in double quotes. Empty finds each PDF that the filters allow.
    public var text: String
    /// The profiles to search, or empty for each profile.
    public var profileIDs: Set<UUID>
    /// The category folders (the first folder of the archive path), or empty for each folder.
    public var categories: Set<String>
    /// The most results to return.
    public var limit: Int

    public init(text: String, profileIDs: Set<UUID> = [], categories: Set<String> = [], limit: Int = 200) {
        self.text = text
        self.profileIDs = profileIDs
        self.categories = categories
        self.limit = limit
    }
}

/// A page whose text matches the query. CLERK-010-R10.
public struct PageMatch: Equatable, Sendable {
    /// The page number, from 1.
    public var page: Int
    /// Up to 200 characters of the page text around the match.
    public var excerpt: String

    public init(page: Int, excerpt: String) {
        self.page = page
        self.excerpt = excerpt
    }
}

/// One PDF that matches a query. CLERK-010-R09, R10.
public struct SearchHit: Equatable, Sendable {
    /// The PDF.
    public var entry: IndexEntry
    /// The pages whose text matches, in page order; empty when only the name or the filing data matched.
    public var pages: [PageMatch]

    public init(entry: IndexEntry, pages: [PageMatch]) {
        self.entry = entry
        self.pages = pages
    }
}

extension ArchiveIndex {
    /// The PDFs that match `query`, newest document date first, at most `query.limit`. CLERK-010-R02, R03, R09, R10.
    public func search(_ query: SearchQuery) throws -> [SearchHit] {
        let terms = SearchTerms.parse(query.text)
        
        // Get entries that match the filters
        let filtered = try filteredEntries(query)
        
        // For each term, get the set of entry IDs that have matching page text
        var termEntrySets: [Set<Int64>] = []
        for term in terms {
            let entryIDs = try entriesWithPageText(term)
            termEntrySets.append(entryIDs)
        }
        
        // Filter entries based on whether they match the search terms in metadata or page text
        var matchingEntries: [(id: Int64, entry: IndexEntry)] = []
        for (id, entry) in filtered {
            // If there are no terms, include all entries
            if terms.isEmpty {
                matchingEntries.append((id: id, entry: entry))
                continue
            }
            
            var matches = true
            for (index, term) in terms.enumerated() {
                let termMatchesMetadata = Self.metadataText(entry).contains(term) // Use Self. to call static method
                let termMatchesPageText = termEntrySets[index].contains(id)
                
                if !termMatchesMetadata && !termMatchesPageText {
                    matches = false
                    break
                }
            }
            
            if matches {
                matchingEntries.append((id: id, entry: entry))
            }
        }
        
        // Sort entries by document date (newest first) then by archive path
        matchingEntries.sort { entry1, entry2 in
            let date1 = entry1.entry.filingData?.documentDate
            let date2 = entry2.entry.filingData?.documentDate
            
            if let date1, let date2 {
                // Compare dates as strings, larger first (newer dates come first)
                return date1 > date2
            } else if let date1 {
                // Entry 1 has a date, entry 2 doesn't - entry 1 comes first
                return true
            } else if let date2 {
                // Entry 2 has a date, entry 1 doesn't - entry 2 comes first
                return false
            } else {
                // Neither has a date - sort by archive path
                return entry1.entry.archivePath < entry2.entry.archivePath
            }
        }
        
        // Take the first query.limit entries
        let limitedEntries = matchingEntries.prefix(query.limit)
        
        // Create SearchHit objects with page matches
        var results: [SearchHit] = []
        for (id, entry) in limitedEntries {
            let pages = try pageMatches(entryID: id, terms: terms)
            results.append(SearchHit(entry: entry, pages: pages))
        }
        
        return results
    }
    
    private func filteredEntries(_ query: SearchQuery) throws -> [(id: Int64, entry: IndexEntry)] {
        let rows = try database.query("SELECT id, \(Self.columnList) FROM entry")
        
        var result: [(id: Int64, entry: IndexEntry)] = []
        for row in rows {
            // Extract ID manually without using asInteger
            let idValue = row[0]
            let idInt64: Int64?
            if case let .integer(int) = idValue {
                idInt64 = int
            } else {
                idInt64 = nil
            }
            
            guard let id = idInt64 else { continue }
            
            let entry = Self.entry(from: Array(row.dropFirst()))
            guard let validEntry = entry else { continue }
            
            // Check profile filter
            if !query.profileIDs.isEmpty && !query.profileIDs.contains(validEntry.profileID) {
                continue
            }
            
            // Check category filter (first folder of archive path)
            if !query.categories.isEmpty {
                let firstFolder = validEntry.archivePath.components(separatedBy: "/").first ?? ""
                if !query.categories.contains(firstFolder) {
                    continue
                }
            }
            
            result.append((id: id, entry: validEntry))
        }
        
        return result
    }
    
    private static func metadataText(_ entry: IndexEntry) -> String {
        var parts: [String] = []
        
        // Add archive path
        parts.append(entry.archivePath)
        
        // Add keywords
        parts.append(contentsOf: entry.keywords)
        
        // Add filing data fields if they exist
        if let filingData = entry.filingData {
            if let originalFilename = filingData.originalFilename {
                parts.append(originalFilename)
            }
            if let filedFilename = filingData.filedFilename {
                parts.append(filedFilename)
            }
            if let entity = filingData.entity {
                parts.append(entity)
            }
            if let documentType = filingData.documentType {
                parts.append(documentType)
            }
            if let category = filingData.category {
                parts.append(category)
            }
            if let documentDate = filingData.documentDate {
                parts.append(documentDate)
            }
        }
        
        return SearchTerms.fold(parts.joined(separator: " "))
    }
    
    private func entriesWithPageText(_ term: String) throws -> Set<Int64> {
        let rows = try database.query(
            "SELECT DISTINCT entry_id FROM page_text WHERE page_text MATCH ?",
            [.text(SearchTerms.ftsPhrase(term))]
        )
        
        // Extract IDs manually without using asInteger
        var result: Set<Int64> = []
        for row in rows {
            if let idValue = row.first {
                if case let .integer(int) = idValue {
                    result.insert(int)
                }
            }
        }
        
        return result
    }
    
    private func pageMatches(entryID: Int64, terms: [String]) throws -> [PageMatch] {
        // Return empty array if no terms
        guard !terms.isEmpty else {
            return []
        }
        
        // Create the FTS5 query with OR for all terms
        let ftsQuery = terms.map(SearchTerms.ftsPhrase).joined(separator: " OR ")
        
        let rows = try database.query(
            """
            SELECT page, snippet(page_text, 0, '', '', '…', 24) FROM page_text
            WHERE page_text MATCH ? AND rowid BETWEEN ? AND ? ORDER BY rowid
            """,
            [.text(ftsQuery)] + Self.pageRows(of: entryID)
        )
        
        var results: [PageMatch] = []
        for row in rows {
            // Extract page manually without using asInteger
            let pageValue = row[0]
            let pageInt64: Int64?
            if case let .integer(int) = pageValue {
                pageInt64 = int
            } else {
                pageInt64 = nil
            }
            
            // Extract snippet manually without using asText
            let snippetValue = row[1]
            let snippetText: String?
            if case let .text(text) = snippetValue {
                snippetText = text
            } else {
                snippetText = nil
            }
            
            guard let page = pageInt64,
                  let snippet = snippetText else {
                continue
            }
            
            // Limit excerpt to 200 characters
            let excerpt = String(snippet.prefix(200))
            
            results.append(PageMatch(page: Int(page), excerpt: excerpt))
        }
        
        return results
    }
}
