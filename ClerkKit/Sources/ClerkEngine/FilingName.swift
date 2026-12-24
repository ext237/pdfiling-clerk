import Foundation

/// The filename of a filed PDF: `<date> - <entity> - <document type>.pdf`. CLERK-004-R15, R16, R19.
/// A part the model did not find is left out, and a missing date is `Date Unknown`.
public enum FilingName {

    /// The most UTF-8 bytes in a filename.
    public static let maxBytes = 255

    /// The highest numeric suffix that `available` tries.
    public static let maxSuffix = 9999

    /// Returns `name` as one safe path component, or nil when nothing is left.
    public static func sanitize(_ name: String) -> String? {
        var text = LogRedaction.redact(name)

        // Replace control characters and specific forbidden characters
        var result = ""
        for scalar in text.unicodeScalars {
            switch scalar {
            case "/", "\\", ":":
                result.append("-")
            default:
                if CharacterSet.controlCharacters.contains(scalar) {
                    result.append("-")
                } else {
                    result.append(String(scalar))
                }
            }
        }
        text = result

        // Trim whitespaces and remove leading dots
        text = text.trimmingCharacters(in: .whitespaces)
        while text.hasPrefix(".") {
            text.removeFirst()
        }
        text = text.trimmingCharacters(in: .whitespaces)

        // Return nil if empty, else the sanitized text
        return text.isEmpty ? nil : text
    }

    /// The date part of a name when the document has no date. The owner chose it on 2026-12-24.
    public static let unknownDate = "Date Unknown"

    /// Returns the filename, with ` (suffix)` before `.pdf` when `suffix` is 2 or more.
    /// The name is the date, or `unknownDate`, then each of the entity and the document type that is left after
    /// `sanitize`. When neither is left, `fallback`, such as the original filename without `.pdf`, takes their place.
    /// Returns nil when nothing is left after the date.
    public static func make(
        date: String?, entity: String?, documentType: String?, fallback: String? = nil, suffix: Int = 1
    ) -> String? {
        var parts = [entity, documentType].compactMap { $0.flatMap(sanitize) }
        if parts.isEmpty, let kept = fallback.flatMap(sanitize) {
            parts = [kept]
        }
        guard !parts.isEmpty else {
            return nil
        }
        // The date was checked as YYYY-MM-DD, YYYY-MM or YYYY. Redaction would treat some dates as numbers.
        let trimmedDate = date?.trimmingCharacters(in: .whitespaces) ?? ""
        let datePart = trimmedDate.isEmpty ? unknownDate : trimmedDate
        let tail = suffix >= 2 ? " (\(suffix)).pdf" : ".pdf"
        return fitted(datePart, parts, tail: tail)
    }

    /// Joins the parts with ` - `. Shortens the longest part after the date, one character at a time,
    /// until the name has at most `maxBytes` UTF-8 bytes.
    private static func fitted(_ datePart: String, _ parts: [String], tail: String) -> String {
        var parts = parts
        func joined() -> String { ([datePart] + parts).joined(separator: " - ") + tail }
        var name = joined()
        while name.utf8.count > maxBytes {
            guard let longest = parts.indices.max(by: { parts[$0].utf8.count < parts[$1].utf8.count }),
                  parts[longest].count > 1 else {
                break
            }
            parts[longest] = String(parts[longest].dropLast()).trimmingCharacters(in: .whitespaces)
            name = joined()
        }
        return name
    }

    /// Returns the first filename that `exists` says is free: no suffix, then ` (2)`, ` (3)`, and on.
    /// Returns nil when the names are invalid, or when each suffix up to `maxSuffix` is taken.
    public static func available(
        date: String?,
        entity: String?,
        documentType: String?,
        fallback: String? = nil,
        exists: (String) -> Bool
    ) -> String? {
        if let name = make(date: date, entity: entity, documentType: documentType, fallback: fallback, suffix: 1),
           !exists(name) {
            return name
        }

        for suffix in 2...maxSuffix {
            if let name = make(date: date, entity: entity, documentType: documentType, fallback: fallback, suffix: suffix),
               !exists(name) {
                return name
            }
        }

        return nil
    }
}
