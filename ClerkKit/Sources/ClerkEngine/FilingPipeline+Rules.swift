import ClerkClassify
import ClerkIndex
import ClerkModel
import ClerkText
import Foundation

/// The classification of one PDF, the place it goes, and the rule that filed it, if any.
struct ClassifiedPDF {
    var classification: ClassificationOutcome?
    var decision: FilingDecision
    /// The rule that filed the PDF in Local Rules mode, or nil.
    var ruleID: UUID?
}

extension FilingPipeline {
    /// The reason of a PDF that no rule matches. CLERK-008-R17.
    static let noRuleMatch = "No sorting rule matches this PDF (no_rule_match)."
    /// The reason of a PDF that rules disagree on. CLERK-008-R18.
    static let ruleConflict = "Two sorting rules give different folders or document types (rule_conflict)."

    /// Classifies the PDF with the model, or in Local Rules mode with the learned rules, and routes it.
    func classifyAndRoute(_ pdf: URL, prepared: TextPreparationResult, profile: PipelineProfile) async throws -> ClassifiedPDF {
        if profile.mode == .localRules {
            return classifyWithRules(prepared, profile: profile)
        }
        var classification = try await classify(prepared, profile: profile)
        var decision = FilingRoute.decide(preparation: prepared, classification: classification)
        if let second = try await readAgain(
            pdf, prepared: prepared, classification: classification, decision: decision, profile: profile) {
            classification = second.classification
            decision = second.decision
        }
        return ClassifiedPDF(classification: classification, decision: decision, ruleID: nil)
    }

    /// CLERK-008-R14 to R18: the active rules of the profile, or of its source profile, checked against the text.
    func classifyWithRules(_ prepared: TextPreparationResult, profile: PipelineProfile) -> ClassifiedPDF {
        guard let text = Self.sampleText(prepared) else {
            return ClassifiedPDF(
                classification: nil, decision: FilingRoute.decide(preparation: prepared, classification: nil), ruleID: nil)
        }
        let owner = profile.ruleOwnerID ?? profileID ?? UUID()
        let rules = (try? self.rules?.activeRules(profileID: owner)) ?? []
        let available = profile.categories.filter { $0.checked && !$0.removed }
        switch RuleMatcher.match(rules, text: text, categories: available) {
        case .matched(let rule, let date):
            let name = available.first { $0.id == rule.categoryID }?.name ?? ""
            let outcome = ClassificationOutcome.classified(
                RuleMatcher.result(for: rule, date: date, categoryName: name), newCategory: false)
            let decision = FilingRoute.decide(preparation: prepared, classification: outcome)
            return ClassifiedPDF(classification: outcome, decision: decision, ruleID: rule.id)
        case .noMatch:
            return Self.review(Self.noRuleMatch)
        case .conflict:
            return Self.review(Self.ruleConflict)
        }
    }

    /// CLERK-008-R01, R19: after a filing, the rule that filed it counts one more PDF; a model filing teaches its rule.
    func learn(from classified: ClassifiedPDF, prepared: TextPreparationResult, profile: PipelineProfile) {
        guard let rules, classified.decision.outcome == .filed else {
            return
        }
        if let ruleID = classified.ruleID {
            try? rules.recordFiling(id: ruleID)
            return
        }
        guard profile.mode != .localRules,
              case .classified(let result, _) = classified.classification,
              let text = Self.sampleText(prepared),
              let owner = profile.ruleOwnerID ?? profileID,
              let rule = RuleProposal.make(
                from: result, text: text, categories: profile.categories, ownerID: owner, now: Date()) else {
            return
        }
        try? rules.save(rule)
    }

    /// The text sample that the model reads, or nil when the text is not ready.
    static func sampleText(_ prepared: TextPreparationResult) -> String? {
        guard case .textReady(_, let sample) = prepared else {
            return nil
        }
        return sample.compactMap(\.text).joined(separator: "\n\n")
    }

    private static func review(_ reason: String) -> ClassifiedPDF {
        ClassifiedPDF(
            classification: nil,
            decision: FilingDecision(place: .reserved(FilingRoute.reviewFolder), outcome: .needsReview, reason: reason),
            ruleID: nil)
    }
}
