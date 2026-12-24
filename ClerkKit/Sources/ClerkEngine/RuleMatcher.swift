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
        let validRules = rules.filter { rule in
            rule.state == .active &&
            categories.first(where: { $0.id == rule.categoryID && !$0.removed }) != nil
        }

        var matches: [(rule: SortingRule, date: String)] = []

        for rule in validRules {
            let allTermsMatch = rule.matchTerms.allSatisfy { term in
                text.range(of: term, options: [.caseInsensitive, .diacriticInsensitive]) != nil
            }

            guard let date = TextDates.date(using: rule.dateMethod, in: text) else {
                continue
            }

            if allTermsMatch {
                matches.append((rule, date))
            }
        }

        guard !matches.isEmpty else {
            return .noMatch
        }

        if matches.count > 1 {
            let firstRule = matches[0].rule

            if !matches.allSatisfy({ $0.rule.categoryID == firstRule.categoryID }) {
                return .conflict
            }

            if !matches.allSatisfy({ $0.rule.documentType.caseInsensitiveCompare(firstRule.documentType) == .orderedSame }) {
                return .conflict
            }
        }

        let bestMatch = matches.reduce(matches[0]) { currentBest, current in
            let currentBestRule = currentBest.rule
            let currentRule = current.rule

            let currentBestTermsCount = currentBestRule.matchTerms.count
            let currentTermsCount = currentRule.matchTerms.count

            if currentTermsCount > currentBestTermsCount {
                return current
            }

            if currentTermsCount == currentBestTermsCount {
                if currentRule.filedCount > currentBestRule.filedCount {
                    return current
                }

                return currentBest
            }

            return currentBest
        }

        return .matched(bestMatch.rule, date: bestMatch.date)
    }

    /// The classification result of a PDF that `rule` matched, as the model would give it.
    public static func result(for rule: SortingRule, date: String, categoryName: String) -> ClassificationResult {
        let dateEvidence = rule.dateMethod.label.map { "The date after \"\($0)\"." } ?? "The first date in the text."

        let filingReason = "The sorting rule for \(rule.issuer) \(rule.documentType) matches."

        let providerAndModel = "local_rules:\(rule.id.uuidString)"

        return ClassificationResult(
            documentDate: date,
            datePrecision: rule.dateMethod.precision,
            dateEvidence: dateEvidence,
            entity: rule.issuer,
            documentType: rule.documentType,
            category: categoryName,
            filingReason: filingReason,
            tags: rule.matchTerms,
            providerAndModel: providerAndModel
        )
    }
}
