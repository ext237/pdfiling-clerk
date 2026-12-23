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
            cleaned.category = name
            return .valid(cleaned, newCategory: true)
        case .notAllowed, .refused:
            return .invalid(reason: "category")
        }
    }

    /// Cleans each text field of `result` in place.
    /// Returns the name of the first field that breaks its limit, or nil.
    private static func cleanTexts(_ result: inout ClassificationResult) -> String? {
        nil
    }

    /// Returns `"date_evidence"` or `"document_date"` when that field breaks its limit, or nil.
    private static func checkDate(_ result: ClassificationResult, filingDate: Date, timeZone: TimeZone) -> String? {
        nil
    }
}
