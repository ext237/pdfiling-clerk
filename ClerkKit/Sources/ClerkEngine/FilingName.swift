import Foundation

/// The filename of a filed PDF: `<date> - <entity> - <document type>.pdf`. CLERK-004-R15, R16, R19.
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

    /// Returns the filename, with ` (suffix)` before `.pdf` when `suffix` is 2 or more.
    /// Returns nil when the entity or the document type is empty after `sanitize`: that is `invalid_result`.
    public static func make(date: String, entity: String, documentType: String, suffix: Int = 1) -> String? {
        // Sanitize entity and document type
        guard let sanitizedEntity = sanitize(entity),
              let sanitizedDocumentType = sanitize(documentType) else {
            return nil
        }

        // Build the tail with suffix if needed
        let tail = suffix >= 2 ? " (\(suffix)).pdf" : ".pdf"

        // Shorten the longer part (in UTF-8 bytes), one character at a time, until the name fits.
        var entity = sanitizedEntity
        var type = sanitizedDocumentType
        var name = "\(date) - \(entity) - \(type)\(tail)"
        while name.utf8.count > maxBytes {
            let shortenEntity = entity.utf8.count >= type.utf8.count
            if shortenEntity, entity.count > 1 {
                entity = String(entity.dropLast()).trimmingCharacters(in: .whitespaces)
            } else if type.count > 1 {
                type = String(type.dropLast()).trimmingCharacters(in: .whitespaces)
            } else if entity.count > 1 {
                entity = String(entity.dropLast()).trimmingCharacters(in: .whitespaces)
            } else {
                break
            }
            name = "\(date) - \(entity) - \(type)\(tail)"
        }

        return name
    }

    /// Returns the first filename that `exists` says is free: no suffix, then ` (2)`, ` (3)`, and on.
    /// Returns nil when the names are invalid, or when each suffix up to `maxSuffix` is taken.
    public static func available(
        date: String,
        entity: String,
        documentType: String,
        exists: (String) -> Bool
    ) -> String? {
        // Try suffix 1 first (no suffix)
        if let name = make(date: date, entity: entity, documentType: documentType, suffix: 1),
           !exists(name) {
            return name
        }

        // Try suffixes from 2 to maxSuffix
        for suffix in 2...maxSuffix {
            if let name = make(date: date, entity: entity, documentType: documentType, suffix: suffix),
               !exists(name) {
                return name
            }
        }

        // All suffixes are taken
        return nil
    }
}
