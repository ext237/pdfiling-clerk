import Foundation

/// The state of a sorting rule. CLERK-008 states.
public enum RuleState: String, Codable, Equatable, Sendable, CaseIterable {
    /// The rule files PDFs in Local Rules mode.
    case active
    /// The user turned the rule off.
    case off
    /// The target folder was removed. **Assign Category** makes the rule active again.
    case suspended
}

/// How a rule finds the document date in the text. CLERK-008 Data.
public struct DateMethod: Codable, Equatable, Sendable {
    /// The words just before the date, such as `Statement Date`, or nil for the first date in the text.
    public var label: String?
    /// How exact the date is: `.day`, `.month` or `.year`.
    public var precision: DatePrecision

    /// Makes a date method.
    public init(label: String?, precision: DatePrecision) {
        self.label = label
        self.precision = precision
    }
}

/// A rule that the app learned from a model filing. It never holds a date, the full text,
/// an account number or an amount. CLERK-008-R03, R04.
public struct SortingRule: Codable, Equatable, Identifiable, Sendable {
    /// The unique ID.
    public var id: UUID
    /// The owner profile: for a linked profile, the profile it is linked to.
    public var profileID: UUID
    /// The issuer, such as `Citizens Bank`.
    public var issuer: String
    /// The document type, such as `Statement`.
    public var documentType: String
    /// 2 to 10 terms that must all occur in the text. The first is the issuer.
    public var matchTerms: [String]
    /// The target folder.
    public var categoryID: UUID
    /// How the rule finds the document date.
    public var dateMethod: DateMethod
    /// The state.
    public var state: RuleState
    /// The number of PDFs that the rule filed.
    public var filedCount: Int
    /// The last change, in seconds since 1970.
    public var updatedAt: Double

    /// Makes a rule.
    public init(
        id: UUID = UUID(),
        profileID: UUID,
        issuer: String,
        documentType: String,
        matchTerms: [String],
        categoryID: UUID,
        dateMethod: DateMethod,
        state: RuleState = .active,
        filedCount: Int = 0,
        updatedAt: Double
    ) {
        self.id = id
        self.profileID = profileID
        self.issuer = issuer
        self.documentType = documentType
        self.matchTerms = matchTerms
        self.categoryID = categoryID
        self.dateMethod = dateMethod
        self.state = state
        self.filedCount = filedCount
        self.updatedAt = updatedAt
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case profileID = "profile_id"
        case issuer
        case documentType = "document_type"
        case matchTerms = "match_terms"
        case categoryID = "category_id"
        case dateMethod = "date_method"
        case state
        case filedCount = "filed_count"
        case updatedAt = "updated_at"
    }
}
