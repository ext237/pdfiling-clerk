import Foundation

/// The filename of a filed PDF: `<date> - <entity> - <document type>.pdf`. CLERK-004-R15, R16, R19.
public enum FilingName {

    /// The most UTF-8 bytes in a filename.
    public static let maxBytes = 255

    /// The highest numeric suffix that `available` tries.
    public static let maxSuffix = 9999

    /// Returns `name` as one safe path component, or nil when nothing is left.
    public static func sanitize(_ name: String) -> String? {
        nil
    }

    /// Returns the filename, with ` (suffix)` before `.pdf` when `suffix` is 2 or more.
    /// Returns nil when the entity or the document type is empty after `sanitize`: that is `invalid_result`.
    public static func make(date: String, entity: String, documentType: String, suffix: Int = 1) -> String? {
        nil
    }

    /// Returns the first filename that `exists` says is free: no suffix, then ` (2)`, ` (3)`, and on.
    /// Returns nil when the names are invalid, or when each suffix up to `maxSuffix` is taken.
    public static func available(
        date: String,
        entity: String,
        documentType: String,
        exists: (String) -> Bool
    ) -> String? {
        nil
    }
}
