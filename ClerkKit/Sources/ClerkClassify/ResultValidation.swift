import ClerkModel
import Foundation

/// The outcome of the validation of one result.
public enum ResultCheck: Equatable, Sendable {
    /// The result passes. `newCategory` is true when its category is not in the list yet.
    case valid(ClassificationResult, newCategory: Bool)
    /// The result breaks a limit. The reason names the field, and never holds the field value.
    case invalid(reason: String)
}

/// Checks a result against the limits of `classification_result`. CLERK-003-R14, R17, CLERK-007-R09, R10, R23.
public enum ResultValidation {

    /// Returns the checked and cleaned result, or the reason it is invalid.
    /// `filingDate` is the day of the filing, in `timeZone`.
    public static func validate(
        _ result: ClassificationResult,
        categories: [FilingCategory],
        filingDate: Date,
        timeZone: TimeZone
    ) -> ResultCheck {
        var cleaned = result
        if let field = cleanTexts(&cleaned) {
            return .invalid(reason: field)
        }
        if let field = checkDate(cleaned, filingDate: filingDate, timeZone: timeZone) {
            return .invalid(reason: field)
        }
        switch CategoryName.check(cleaned.category, in: categories) {
        case .existing(let found):
            cleaned.category = found.name
            return .valid(cleaned, newCategory: false)
        case .new(let name):
            // A model often writes a new name in lowercase; folder names are in Title Case.
            cleaned.category = CategoryName.titleCased(name)
            return .valid(cleaned, newCategory: true)
        case .notAllowed, .refused:
            return .invalid(reason: "category")
        }
    }

    /// Cleans each text field of `result` in place.
    /// Returns the name of the first field that breaks its limit, or nil.
    private static func cleanTexts(_ result: inout ClassificationResult) -> String? {
        // Clean entity with limit 80
        let (entityValue, entityOk) = cleanOptional(result.entity, limit: 80)
        if !entityOk {
            return "entity"
        }
        result.entity = entityValue

        // Clean documentType with limit 80
        let (docTypeValue, docTypeOk) = cleanOptional(result.documentType, limit: 80)
        if !docTypeOk {
            return "document_type"
        }
        result.documentType = docTypeValue

        // Clean dateEvidence with limit 300
        let (dateValue, dateOk) = cleanOptional(result.dateEvidence, limit: 300)
        if !dateOk {
            return "date_evidence"
        }
        result.dateEvidence = dateValue

        // Clean filingReason - this is the key part that might be wrong
        let cleanedReason = clean(result.filingReason)
        if cleanedReason.isEmpty || cleanedReason.count > 200 || hasControl(cleanedReason) {
            return "filing_reason"
        }
        result.filingReason = cleanedReason

        // Clean tags
        var cleanedTags: [String] = []
        for tag in result.tags {
            let cleanedTag = clean(tag)
            if cleanedTag.isEmpty {
                continue
            }
            if cleanedTag.count > 40 || hasControl(cleanedTag) {
                return "tags"
            }
            cleanedTags.append(cleanedTag)
        }
        if cleanedTags.count > 10 {
            return "tags"
        }
        result.tags = cleanedTags

        return nil
    }

    /// Returns `"date_evidence"` or `"document_date"` when that field breaks its limit, or nil.
    private static func checkDate(_ result: ClassificationResult, filingDate: Date, timeZone: TimeZone) -> String? {
        let date = result.documentDate?.trimmingCharacters(in: .whitespacesAndNewlines)

        // When precision is none, check if date is nil or not
        if result.datePrecision == .none {
            return date != nil ? "document_date" : nil
        }

        // When dateEvidence is nil, return "date_evidence"
        if result.dateEvidence == nil {
            return "date_evidence"
        }

        // When date is nil, return "document_date"
        guard let date else {
            return "document_date"
        }

        // Check that date is not empty
        if date.isEmpty {
            return "document_date"
        }

        // Split date at "-" into parts
        let parts = date.split(separator: "-").map(String.init)

        // Check part counts and lengths based on precision
        switch result.datePrecision {
        case .year:
            if parts.count != 1 || parts[0].count != 4 {
                return "document_date"
            }
        case .month:
            if parts.count != 2 || parts[0].count != 4 || parts[1].count != 2 {
                return "document_date"
            }
        case .day:
            if parts.count != 3 || parts[0].count != 4 || parts[1].count != 2 || parts[2].count != 2 {
                return "document_date"
            }
        case .none:
            // Already handled above
            break
        }

        // Check that all parts are ASCII digits
        for part in parts {
            if !part.allSatisfy({ $0.isASCII && $0.isNumber }) {
                return "document_date"
            }
        }

        // Convert parts to integers
        var year: Int?
        var month: Int?
        var day: Int?

        switch result.datePrecision {
        case .year:
            year = Int(parts[0])
        case .month:
            year = Int(parts[0])
            month = Int(parts[1])
        case .day:
            year = Int(parts[0])
            month = Int(parts[1])
            day = Int(parts[2])
        case .none:
            break
        }

        // Check month validity
        if let monthValue = month, monthValue < 1 || monthValue > 12 {
            return "document_date"
        }

        // For day precision, check if the date is valid using calendar
        if result.datePrecision == .day, let year, let month, let day {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            let components = DateComponents(year: year, month: month, day: day)
            if !components.isValidDate(in: calendar) {
                return "document_date"
            }
        }

        // Check that date is not later than filing date
        if year != nil {
            let formatter = DateFormatter()
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = timeZone
            formatter.dateFormat = "yyyy-MM-dd"

            let today = formatter.string(from: filingDate)
            let datePrefix = String(today.prefix(date.count))

            if date > datePrefix {
                return "document_date"
            }
        }

        return nil
    }

    /// Cleans whitespace and newlines from text
    private static func clean(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Checks if text contains control characters
    private static func hasControl(_ text: String) -> Bool {
        text.unicodeScalars.contains { CharacterSet.controlCharacters.contains($0) }
    }

    /// Cleans an optional string with a character limit
    private static func cleanOptional(_ text: String?, limit: Int) -> (value: String?, ok: Bool) {
        guard let text else {
            return (nil, true)
        }

        let cleaned = clean(text)
        if cleaned.isEmpty {
            return (nil, true)
        }

        if cleaned.count > limit || hasControl(cleaned) {
            return (nil, false)
        }

        return (cleaned, true)
    }
}
