import Foundation

/// Why a new category name is refused.
public enum CategoryNameProblem: Equatable, Sendable {
    /// The name is empty after trimming.
    case empty
    /// The name has more than 60 characters.
    case tooLong
    /// The name is not one safe path component.
    case unsafe
    /// The name has a run of 6 or more digits, or a money amount.
    case privateData
    /// The name is a reserved folder name.
    case reserved
}

/// The result of `CategoryName.check`.
public enum CategoryNameCheck: Equatable, Sendable {
    /// The name matches this checked category. Use its stored spelling.
    case existing(FilingCategory)
    /// The name matches this unchecked or removed category. The result is `invalid_result`.
    case notAllowed(FilingCategory)
    /// The name matches no category and passes each rule. The value is the trimmed name.
    case new(String)
    /// The name matches no category and breaks a rule.
    case refused(CategoryNameProblem)
}

/// The rules for category names. CLERK-007-R09, R10, R12, R13, R14, R23, R28, R29.
public enum CategoryName {

    /// The most characters in a category name.
    public static let maxLength = 60

    /// The reserved folder names. No category has one of these names.
    public static let reservedNames = ["Possible Duplicates", "password-protected", "needs-review"]

    /// The words that the comparison ignores.
    public static let fillerWords: Set<String> = ["document", "documents", "docs", "files", "papers", "records"]

    /// The form of `name` that the comparison uses.
    public static func comparisonKey(_ name: String) -> String {
        ""
    }

    /// Returns the first rule that a new name breaks, or nil.
    public static func problem(_ name: String) -> CategoryNameProblem? {
        nil
    }

    /// Compares `name` with `categories`, then checks a new name against the rules.
    public static func check(_ name: String, in categories: [FilingCategory]) -> CategoryNameCheck {
        .refused(.empty)
    }
}
