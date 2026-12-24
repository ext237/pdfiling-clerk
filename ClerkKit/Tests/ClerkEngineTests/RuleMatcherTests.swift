import ClerkEngine
import ClerkModel
import Foundation
import Testing

@Suite struct RuleMatcherTests {
    static let owner = UUID()
    static let banks = FilingCategory(id: UUID(), profileID: owner, name: "Banks", checked: true, removed: false, source: .starter)
    static let taxes = FilingCategory(id: UUID(), profileID: owner, name: "Taxes", checked: true, removed: false, source: .starter)
    static let gone = FilingCategory(id: UUID(), profileID: owner, name: "Old", checked: true, removed: true, source: .user)
    static let categories = [banks, taxes, gone]
    static let text = "CITIZENS BANK\nChecking Statement\nStatement Date: April 30, 2026\nOpened 01/05/2020"

    static func rule(
        _ terms: [String], type: String = "Statement", category: FilingCategory = banks, label: String? = "Statement Date",
        state: RuleState = .active, count: Int = 0
    ) -> SortingRule {
        SortingRule(
            profileID: owner, issuer: terms[0], documentType: type, matchTerms: terms, categoryID: category.id,
            dateMethod: DateMethod(label: label, precision: .day), state: state, filedCount: count, updatedAt: 0)
    }

    @Test func aRuleMatchesWhenEachTermAndTheDateAreFound() {
        let rule = Self.rule(["Citizens Bank", "checking"])
        #expect(RuleMatcher.match([rule], text: Self.text, categories: Self.categories) == .matched(rule, date: "2026-04-30"))
    }

    @Test func aMissingTermOrDateIsNoMatch() {
        let missingTerm = Self.rule(["Citizens Bank", "savings"])
        let missingDate = Self.rule(["Citizens Bank", "checking"], label: "Due Date")
        #expect(RuleMatcher.match([missingTerm, missingDate], text: Self.text, categories: Self.categories) == .noMatch)
        #expect(RuleMatcher.match([], text: Self.text, categories: Self.categories) == .noMatch)
    }

    @Test func onlyActiveRulesWithAFolderCount() {
        let off = Self.rule(["Citizens Bank", "checking"], state: .off)
        let suspended = Self.rule(["Citizens Bank", "checking"], state: .suspended)
        let removedFolder = Self.rule(["Citizens Bank", "checking"], category: Self.gone)
        let unknown = SortingRule(
            profileID: Self.owner, issuer: "Citizens Bank", documentType: "Statement", matchTerms: ["Citizens Bank", "checking"],
            categoryID: UUID(), dateMethod: DateMethod(label: nil, precision: .day), updatedAt: 0)
        #expect(RuleMatcher.match([off, suspended, removedFolder, unknown], text: Self.text, categories: Self.categories)
            == .noMatch)
    }

    @Test func rulesThatDisagreeAreAConflict() {
        let bank = Self.rule(["Citizens Bank", "checking"])
        let tax = Self.rule(["Citizens Bank", "Statement"], category: Self.taxes)
        #expect(RuleMatcher.match([bank, tax], text: Self.text, categories: Self.categories) == .conflict)
        let other = Self.rule(["Citizens Bank", "Statement"], type: "Notice")
        #expect(RuleMatcher.match([bank, other], text: Self.text, categories: Self.categories) == .conflict)
    }

    @Test func rulesThatAgreeGiveTheOneWithMostTermsThenMostFilings() {
        let short = Self.rule(["Citizens Bank", "checking"], count: 9)
        let long = Self.rule(["Citizens Bank", "checking", "Opened"], type: "STATEMENT", label: nil)
        #expect(RuleMatcher.match([short, long], text: Self.text, categories: Self.categories) == .matched(long, date: "2026-04-30"))
        let busy = Self.rule(["Citizens Bank", "Statement"], count: 12)
        #expect(RuleMatcher.match([short, busy], text: Self.text, categories: Self.categories) == .matched(busy, date: "2026-04-30"))
    }

    @Test func aMatchGivesAResultLikeTheModel() {
        let rule = Self.rule(["Citizens Bank", "checking"])
        let result = RuleMatcher.result(for: rule, date: "2026-04-30", categoryName: "Banks")
        #expect(result.documentDate == "2026-04-30")
        #expect(result.datePrecision == .day)
        #expect(result.dateEvidence == "The date after \"Statement Date\".")
        #expect(result.entity == "Citizens Bank")
        #expect(result.documentType == "Statement")
        #expect(result.category == "Banks")
        #expect(result.filingReason == "The sorting rule for Citizens Bank Statement matches.")
        #expect(result.tags == ["Citizens Bank", "checking"])
        #expect(result.providerAndModel == "local_rules:\(rule.id.uuidString)")
        let first = RuleMatcher.result(for: Self.rule(["Citizens Bank", "checking"], label: nil), date: "2026-04-30", categoryName: "Banks")
        #expect(first.dateEvidence == "The first date in the text.")
    }
}
