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
        fatalError("Not built yet.")
    }
}
