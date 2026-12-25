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
    /// The lowercase names are the old names of the same folders, so an old folder is still skipped.
    public static let reservedNames = [
        "Possible Duplicates", "Password Protected", "Needs Review", "Original Copies",
        "password-protected", "needs-review",
    ]

    /// The words that the comparison ignores.
    public static let fillerWords: Set<String> = ["document", "documents", "docs", "files", "papers", "records"]

    /// Regular expressions for private data detection
    private static let sixOrMoreDigitsRegex = try? NSRegularExpression(pattern: #"\d(?:[ -]?\d){5,}"#)
    private static let currencyRegex = try? NSRegularExpression(pattern: #"\p{Sc}\s?\d"#)
    private static let moneyAmountRegex = try? NSRegularExpression(pattern: #"\d[\d,]*\.\d{2}\b"#)
    private static let currencyCodeRegex = try? NSRegularExpression(pattern: #"\b\d+(?:[.,]\d+)?\s?(?:USD|EUR|GBP|CAD|AUD|JPY|CHF)\b"#)

    /// The form of `name` that the comparison uses.
    public static func comparisonKey(_ name: String) -> String {
        // 1. Lowercase name
        let lowercased = name.lowercased()

        // 2. Split into words at spaces, hyphens, and underscores. Drop empty words.
        let words = lowercased.components(separatedBy: CharacterSet(charactersIn: " -_")).filter { !$0.isEmpty }

        // 3. Drop each word that is in fillerWords
        let filteredWords = words.filter { !fillerWords.contains($0) }

        // 4. Remove one final 's' from each word (if it exists)
        let depluralizedWords = filteredWords.map { word in
            if word.hasSuffix("s") {
                return String(word.dropLast())
            }
            return word
        }

        // 5. Join the words with no separator
        return depluralizedWords.joined()
    }

    /// Returns the first rule that a new name breaks, or nil.
    public static func problem(_ name: String) -> CategoryNameProblem? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)

        // 1. Empty name check
        if trimmed.isEmpty {
            return .empty
        }

        // 2. Too long check
        if trimmed.count > maxLength {
            return .tooLong
        }

        // 3. Unsafe characters check
        if name.first == "." || name.contains("/") || name.contains(":") {
            return .unsafe
        }

        // Check for control characters in unicodeScalars
        let controlCharacters = CharacterSet.controlCharacters
        if name.unicodeScalars.contains(where: { controlCharacters.contains($0) }) {
            return .unsafe
        }

        // 4. Private data check
        if Self.sixOrMoreDigitsRegex?.firstMatch(in: name, range: NSRange(location: 0, length: name.utf16.count)) != nil ||
           Self.currencyRegex?.firstMatch(in: name, range: NSRange(location: 0, length: name.utf16.count)) != nil ||
           Self.moneyAmountRegex?.firstMatch(in: name, range: NSRange(location: 0, length: name.utf16.count)) != nil ||
           Self.currencyCodeRegex?.firstMatch(in: name, range: NSRange(location: 0, length: name.utf16.count)) != nil {
            return .privateData
        }

        // 5. Reserved names check
        let key = comparisonKey(trimmed)
        if reservedNames.contains(where: { comparisonKey($0) == key }) {
            return .reserved
        }

        return nil
    }

    /// Compares `name` with `categories`, then checks a new name against the rules.
    public static func check(_ name: String, in categories: [FilingCategory]) -> CategoryNameCheck {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)

        // When trimmed name is empty, return .refused(.empty)
        if trimmed.isEmpty {
            return .refused(.empty)
        }

        let key = comparisonKey(trimmed)

        // When key is not empty, find categories with the same key
        if !key.isEmpty {
            // Find all categories that match this key
            let matchingCategories = categories.filter { comparisonKey($0.name) == key }

            // Check for checked and not removed categories first
            if let checkedCategory = matchingCategories.first(where: { $0.checked && !$0.removed }) {
                return .existing(checkedCategory)
            }

            // If there's any match, return .notAllowed with the first one
            if let firstMatch = matchingCategories.first {
                return .notAllowed(firstMatch)
            }
        }

        // When problem(trimmed) is not nil, return .refused(problem)
        if let problem = problem(trimmed) {
            return .refused(problem)
        }

        // Return .new(trimmed)
        return .new(trimmed)
    }
}
