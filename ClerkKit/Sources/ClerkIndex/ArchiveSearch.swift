import Foundation

extension ArchiveIndex {
    /// The PDFs that match `query`, newest document date first, at most `query.limit`. CLERK-010-R02, R03, R09, R10.
    public func search(_ query: SearchQuery) throws -> [SearchHit] {
        let terms = SearchTerms.parse(query.text)

        let filtered = try filteredEntries(query)

        var termEntrySets: [Set<Int64>] = []
        for term in terms {
            let entryIDs = try entriesWithPageText(term)
            termEntrySets.append(entryIDs)
        }

        var matchingEntries: [(id: Int64, entry: IndexEntry)] = []
        for (id, entry) in filtered {
            if terms.isEmpty {
                matchingEntries.append((id: id, entry: entry))
                continue
            }

            var matches = true
            for (index, term) in terms.enumerated() {
                let termMatchesMetadata = Self.metadataText(entry).contains(term)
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

        matchingEntries.sort { entry1, entry2 in
            let date1 = entry1.entry.filingData?.documentDate
            let date2 = entry2.entry.filingData?.documentDate

            if let date1, let date2 {
                return date1 > date2
            } else if date1 != nil {
                return true
            } else if date2 != nil {
                return false
            } else {
                return entry1.entry.archivePath < entry2.entry.archivePath
            }
        }

        let limitedEntries = matchingEntries.prefix(query.limit)

        var results: [SearchHit] = []
        for (id, entry) in limitedEntries {
            let pages = try pageMatches(entryID: id, terms: terms)
            results.append(SearchHit(entry: entry, pages: pages))
        }

        return results
    }

}
