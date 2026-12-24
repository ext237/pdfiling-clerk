import ClerkEngine
import ClerkModel
import Foundation
import Testing

@Suite struct RuleProposalTests {
    static let owner = UUID()
    static let banks = FilingCategory(id: UUID(), profileID: owner, name: "Banks", checked: true, removed: false, source: .starter)
    static let gone = FilingCategory(id: UUID(), profileID: owner, name: "Old", checked: true, removed: true, source: .user)
    static let now = Date(timeIntervalSince1970: 1_800_000_000)
    static let text = """
        Citizens Bank
        Checking Statement
        Account number 1234567890
        Statement Date: April 30, 2026
        Opened 01/05/2020
        Ending balance $1,234.56
        """

    static func result(
        date: String? = "2026-04-30", precision: DatePrecision = .day, evidence: String? = "Statement Date: April 30, 2026",
        entity: String? = "Citizens Bank", type: String? = "Statement", category: String = "banks",
        tags: [String] = ["checking", "Account number 1234567890", "$1,234.56", "April 30, 2026", "no", "mortgage"]
    ) -> ClassificationResult {
        ClassificationResult(
            documentDate: date, datePrecision: precision, dateEvidence: evidence, entity: entity, documentType: type,
            category: category, filingReason: "A bank statement.", tags: tags, providerAndModel: "ollama:m")
    }

    static func make(_ result: ClassificationResult, text: String = text) -> SortingRule? {
        RuleProposal.make(from: result, text: text, categories: [gone, banks], ownerID: owner, now: now)
    }

    @Test func aGoodFilingGivesASafeRule() throws {
        let rule = try #require(Self.make(Self.result()))
        #expect(rule.profileID == Self.owner)
        #expect(rule.issuer == "Citizens Bank")
        #expect(rule.documentType == "Statement")
        #expect(rule.matchTerms == ["Citizens Bank", "Statement", "checking"])
        #expect(rule.categoryID == Self.banks.id)
        #expect(rule.dateMethod == DateMethod(label: "Statement Date", precision: .day))
        #expect(rule.state == .active)
        #expect(rule.filedCount == 0)
        #expect(rule.updatedAt == 1_800_000_000)
    }

    @Test func privateValuesAreNeverTerms() {
        #expect(RuleProposal.isSafe("Citizens Bank"))
        #expect(RuleProposal.isSafe("Form 1099"))
        #expect(!RuleProposal.isSafe("Account 1234567890"))
        #expect(!RuleProposal.isSafe("Card 4111 1111 1111"))
        #expect(!RuleProposal.isSafe("$45"))
        #expect(!RuleProposal.isSafe("Balance 1,234.56"))
        #expect(!RuleProposal.isSafe("April 30, 2026"))
        #expect(!RuleProposal.isSafe("2026-04-30"))
    }

    @Test func noRuleWithoutTheIssuerInTheText() {
        #expect(Self.make(Self.result(entity: "Chase")) == nil)
        #expect(Self.make(Self.result(entity: nil)) == nil)
        #expect(Self.make(Self.result(type: nil)) == nil)
    }

    @Test func noRuleWithFewerThanTwoTerms() {
        #expect(Self.make(Self.result(type: "Notice", tags: [])) == nil)
    }

    @Test func noRuleForAFolderThatIsNotThere() {
        #expect(Self.make(Self.result(category: "Old")) == nil)
        #expect(Self.make(Self.result(category: "Taxes")) == nil)
    }

    @Test func noRuleWhenTheDateIsNotFoundAgain() {
        #expect(Self.make(Self.result(date: nil, precision: .none, evidence: nil)) == nil)
        #expect(Self.make(Self.result(date: "2026-05-01", evidence: "May 1, 2026")) == nil)
    }

    @Test func atMostTenTermsWithNoRepeat() throws {
        let words = ["Ending", "balance", "Opened", "Account", "number", "Checking", "checking", "Date", "Statement",
                     "Citizens", "Bank"]
        let rule = try #require(Self.make(Self.result(tags: words)))
        #expect(rule.matchTerms.count == 10)
        #expect(rule.matchTerms.prefix(3) == ["Citizens Bank", "Statement", "Ending"])
        #expect(Set(rule.matchTerms.map { $0.lowercased() }).count == 10)
    }

    @Test func theDateMethodFallsBackToTheFirstDate() {
        let plain = "Citizens Bank Statement April 30, 2026 page 1"
        let bare = Self.result(evidence: "April 30, 2026")
        #expect(RuleProposal.dateMethod(of: bare, text: plain) == DateMethod(label: nil, precision: .day))
        let wrongLabel = Self.result(evidence: "Closing: April 30, 2026")
        #expect(RuleProposal.dateMethod(of: wrongLabel, text: plain) == DateMethod(label: nil, precision: .day))
        let month = Self.result(date: "2026-04", precision: .month, evidence: "Period: April 2026")
        #expect(RuleProposal.dateMethod(of: month, text: "Bank. Period: April 2026") == DateMethod(label: "Period", precision: .month))
    }

    @Test func aLabelWithDigitsOrTooLongIsNotKept() {
        let text = "Ref 12 date April 30, 2026"
        #expect(RuleProposal.dateMethod(of: Self.result(evidence: "Ref 12 date April 30, 2026"), text: text)
            == DateMethod(label: nil, precision: .day))
    }
}
