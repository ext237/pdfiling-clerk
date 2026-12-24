import Foundation

/// Database-row conversion helpers for the archive index.
extension ArchiveIndex {
    /// Converts a database row into an index entry.
    static func entry(from row: [SQLiteValue]) -> IndexEntry? {
        guard row.count >= 12 else { return nil }

        let profileID = UUID(uuidString: text(from: row[0]) ?? "")
        let archivePath = text(from: row[1]) ?? ""
        let byteSize = integer(from: row[2]) ?? 0
        let modifiedAt = real(from: row[3]) ?? 0.0
        let currentFingerprint = text(from: row[4]) ?? ""
        let originalFingerprint = text(from: row[5])
        let originalByteSize = integer(from: row[6])
        let pageCount = Int(integer(from: row[7]) ?? 0)
        let keywordsString = text(from: row[8]) ?? "[]"
        let tagsWritten = (integer(from: row[9]) ?? 0) != 0
        let filingDataString = text(from: row[10])
        let textRead = (integer(from: row[11]) ?? 0) != 0
        let keywords = decodeKeywords(keywordsString)
        let filingData = decodeFilingData(filingDataString)

        // A row whose profile ID cannot be read belongs to no profile, so it is skipped.
        guard let profileID else { return nil }
        return IndexEntry(profileID: profileID, archivePath: archivePath, byteSize: byteSize,
                          modifiedAt: modifiedAt, currentFingerprint: currentFingerprint,
                          originalFingerprint: originalFingerprint, originalByteSize: originalByteSize,
                          pageCount: pageCount, keywords: keywords, tagsWritten: tagsWritten,
                          filingData: filingData, textRead: textRead)
    }

    /// Decodes the stored keyword list.
    private static func decodeKeywords(_ string: String) -> [String] {
        guard let data = string.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([String].self, from: data)) ?? []
    }

    /// Decodes the stored filing data.
    private static func decodeFilingData(_ string: String?) -> FilingData? {
        guard let data = string?.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(FilingData.self, from: data)
    }

    /// Returns text storage from a database value.
    private static func text(from value: SQLiteValue) -> String? {
        if case let .text(text) = value { return text }
        return nil
    }

    /// Returns integer storage from a database value.
    private static func integer(from value: SQLiteValue) -> Int64? {
        if case let .integer(integer) = value { return integer }
        return nil
    }

    /// Returns real-number storage from a database value.
    private static func real(from value: SQLiteValue) -> Double? {
        if case let .real(real) = value { return real }
        return nil
    }
}
