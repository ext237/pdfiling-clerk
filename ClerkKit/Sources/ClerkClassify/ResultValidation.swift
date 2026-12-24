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
        let (entityValue, entityOk) = cleanOptional(result.entity, limit: 80)
        if !entityOk {
            return "entity"
        }
        result.entity = entityValue

        let (docTypeValue, docTypeOk) = cleanOptional(result.documentType, limit: 80)
        if !docTypeOk {
            return "document_type"
        }
        result.documentType = docTypeValue

        let (dateValue, dateOk) = cleanOptional(result.dateEvidence, limit: 300)
        if !dateOk {
            return "date_evidence"
        }
        result.dateEvidence = dateValue

        let cleanedReason = clean(result.filingReason)
        if cleanedReason.isEmpty || cleanedReason.count > 200 || hasControl(cleanedReason) {
            return "filing_reason"
        }
        result.filingReason = cleanedReason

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

        if result.datePrecision == .none {
            return date != nil ? "document_date" : nil
        }

        if result.dateEvidence == nil {
            return "date_evidence"
        }

        guard let date else {
            return "document_date"
        }

        guard let parts = dateParts(date, precision: result.datePrecision) else {
            return "document_date"
        }
        guard let components = dateComponents(from: parts, precision: result.datePrecision) else {
            return "document_date"
        }
        guard validDate(components, precision: result.datePrecision, timeZone: timeZone) else {
            return "document_date"
        }
        return isFutureDate(date, filingDate: filingDate, timeZone: timeZone)
            ? "document_date" : nil
    }

    /// Splits and validates the numeric parts of a document date.
    private static func dateParts(_ date: String, precision: DatePrecision) -> [String]? {
        guard !date.isEmpty else { return nil }
        let parts = date.split(separator: "-").map(String.init)
        let expectedLengths: [Int]
        switch precision {
        case .year: expectedLengths = [4]
        case .month: expectedLengths = [4, 2]
        case .day: expectedLengths = [4, 2, 2]
        case .none: return nil
        }
        guard parts.count == expectedLengths.count,
              zip(parts, expectedLengths).allSatisfy({ $0.count == $1 }),
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }) else {
            return nil
        }
        return parts
    }

    /// Converts validated date parts into calendar components.
    private static func dateComponents(from parts: [String], precision: DatePrecision) -> DateComponents? {
        guard let year = Int(parts[0]) else { return nil }
        let month = parts.count > 1 ? Int(parts[1]) : nil
        let day = parts.count > 2 ? Int(parts[2]) : nil
        guard month.map({ (1...12).contains($0) }) ?? true,
              day.map({ (1...31).contains($0) }) ?? true else { return nil }
        switch precision {
        case .year: return DateComponents(year: year)
        case .month: return DateComponents(year: year, month: month)
        case .day: return DateComponents(year: year, month: month, day: day)
        case .none: return nil
        }
    }

    /// Checks calendar validity for a day-precision date.
    private static func validDate(_ components: DateComponents, precision: DatePrecision, timeZone: TimeZone) -> Bool {
        guard precision == .day else { return true }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return components.isValidDate(in: calendar)
    }

    /// Reports whether a date is later than the filing date at its precision.
    private static func isFutureDate(
        _ date: String,
        filingDate: Date,
        timeZone: TimeZone
    ) -> Bool {
        var formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        let today = formatter.string(from: filingDate)
        let datePrefix = String(today.prefix(date.count))
        return date > datePrefix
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
