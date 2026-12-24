import ClerkModel
import Foundation

/// Paging operations for filing history.
extension FilingHistory {
    /// Up to `limit` entries, newest first, older than the entry `before` (nil for the first page).
    /// `profileID` nil means each profile. `search` matches the old name or the new location, ignoring case;
    /// an empty `search` matches each entry.
    public func page(profileID: UUID?, search: String, before: Int64?, limit: Int) throws -> [HistoryEntry] {
        let filters = makeFilters(profileID: profileID, search: search, before: before)
        var values = filters.values
        values.append(.integer(Int64(limit)))
        let rows = try database.query(makeQuery(filters: filters), values)
        return try rows.compactMap(makeEntry)
    }

    /// The query filters and bound values for a history page.
    private struct PageFilters {
        /// SQL predicates.
        let parts: [String]
        /// Values bound to the predicates.
        let values: [SQLiteValue]
    }

    /// Builds filters for a history page.
    private func makeFilters(profileID: UUID?, search: String, before: Int64?) -> PageFilters {
        var parts: [String] = []
        var values: [SQLiteValue] = []
        if let before {
            parts.append("id < ?")
            values.append(.integer(before))
        }
        if let profileID {
            parts.append("profile_id = ?")
            values.append(.text(profileID.uuidString))
        }
        if !search.isEmpty {
            let pattern = "%\(escapeLike(search))%"
            parts.append("(old_name LIKE ? ESCAPE '\\' OR new_location LIKE ? ESCAPE '\\')")
            values.append(.text(pattern))
            values.append(.text(pattern))
        }
        return PageFilters(parts: parts, values: values)
    }

    /// Escapes characters with special meaning in a LIKE pattern.
    private func escapeLike(_ search: String) -> String {
        search.map { char in
            switch char {
            case "\\", "%", "_": return "\\\(char)"
            default: return String(char)
            }
        }.joined()
    }

    /// Builds the history page query.
    private func makeQuery(filters: PageFilters) -> String {
        var query = "SELECT id, time, profile_id, profile_name, old_name, new_location, path, outcome, reason, filed_by FROM history"
        if !filters.parts.isEmpty {
            query += " WHERE \(filters.parts.joined(separator: " AND "))"
        }
        query += " ORDER BY id DESC LIMIT ?"
        return query
    }

    /// Decodes one database row into a history entry.
    private func makeEntry(_ row: [SQLiteValue]) throws -> HistoryEntry? {
        guard row.count >= 10,
              let entryID = row[0].asInteger(),
              let time = row[1].asReal(),
              let profileIDString = row[2].asText(),
              let profileName = row[3].asText(),
              let oldName = row[4].asText(),
              let newLocation = row[5].asText(),
              let path = row[6].asText(),
              let outcomeString = row[7].asText(),
              let reason = row[8].asText(),
              let filedBy = row[9].asText(),
              let profileID = UUID(uuidString: profileIDString),
              let outcome = FilingOutcome(rawValue: outcomeString) else {
            return nil
        }
        return HistoryEntry(entryID: entryID, time: time, profileID: profileID, profileName: profileName,
                            oldName: oldName, newLocation: newLocation, path: path, outcome: outcome,
                            reason: reason, filedBy: filedBy)
    }
}
