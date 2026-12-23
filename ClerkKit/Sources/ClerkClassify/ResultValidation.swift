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
        .invalid(reason: "not built")
    }
}
