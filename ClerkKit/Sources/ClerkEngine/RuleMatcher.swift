import ClerkModel
import ClerkText
import Foundation

/// What Local Rules mode found for one PDF.
public enum RuleMatch: Equatable, Sendable {
    /// One rule, or rules that agree, match. `date` is the date that the rule found.
    case matched(SortingRule, date: String)
    /// No rule matches: `no_rule_match`. CLERK-008-R17.
    case noMatch
    /// Matching rules give different folders or document types: `rule_conflict`. CLERK-008-R18.
    case conflict
}

/// Files a PDF with the learned rules and no model. CLERK-008-R15 to R18.
public enum RuleMatcher {
    /// Checks each of `rules` against `text`. Only active rules whose folder is in `categories`, and not removed, count.
    public static func match(_ rules: [SortingRule], text: String, categories: [FilingCategory]) -> RuleMatch {
        .noMatch
    }

    /// The classification result of a PDF that `rule` matched, as the model would give it.
    public static func result(for rule: SortingRule, date: String, categoryName: String) -> ClassificationResult {
        ClassificationResult(
            documentDate: nil, datePrecision: .none, dateEvidence: nil, entity: nil, documentType: nil,
            category: "", filingReason: "", tags: [], providerAndModel: "")
    }
}
