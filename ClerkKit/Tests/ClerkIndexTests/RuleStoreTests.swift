import ClerkIndex
import ClerkModel
import Foundation
import Testing

@Suite struct RuleStoreTests {
    static let home = UUID()
    static let work = UUID()
    static let banks = UUID()
    static let taxes = UUID()

    static func store() throws -> (RuleStore, URL) {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("RuleStoreTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(RuleStore.fileName)
        return (try RuleStore(url: url), url)
    }

    static func rule(
        _ issuer: String, type: String = "Statement", profile: UUID = home, category: UUID = banks,
        terms: [String]? = nil, label: String? = "Statement Date", time: Double = 100
    ) -> SortingRule {
        SortingRule(
            profileID: profile, issuer: issuer, documentType: type, matchTerms: terms ?? [issuer, type],
            categoryID: category, dateMethod: DateMethod(label: label, precision: .day), updatedAt: time)
    }

    @Test func aSavedRuleReadsBackAfterAReopen() throws {
        let (store, url) = try Self.store()
        let rule = Self.rule("Citizens Bank", terms: ["Citizens Bank", "Statement", "checking"], label: nil)
        try store.save(rule)
        let again = try RuleStore(url: url)
        #expect(try again.rules(profileID: nil) == [rule])
        #expect(try again.rule(id: rule.id) == rule)
        #expect(try again.rule(id: UUID()) == nil)
    }

    @Test func theSameIssuerAndTypeUpdatesTheRuleAndKeepsItsState() throws {
        let (store, _) = try Self.store()
        let first = Self.rule("Citizens Bank")
        try store.save(first)
        try store.setState(.off, id: first.id)
        try store.recordFiling(id: first.id)
        let second = Self.rule("CITIZENS  bank", type: "statement", category: Self.taxes, terms: ["Citizens", "Bank"],
                               label: "Date", time: 200)
        try store.save(second)
        try store.save(second)
        let saved = try store.rules(profileID: Self.home)
        #expect(saved.count == 1)
        let rule = try #require(saved.first)
        #expect(rule.id == first.id)
        #expect(rule.state == .off)
        #expect(rule.filedCount == 1)
        #expect(rule.issuer == "CITIZENS  bank")
        #expect(rule.matchTerms == ["Citizens", "Bank"])
        #expect(rule.categoryID == Self.taxes)
        #expect(rule.dateMethod == DateMethod(label: "Date", precision: .day))
        #expect(rule.updatedAt == 200)
    }

    @Test func rulesAreListedByProfileAndSorted() throws {
        let (store, _) = try Self.store()
        try store.save(Self.rule("Zeta Power"))
        try store.save(Self.rule("Acme", type: "Invoice"))
        try store.save(Self.rule("Acme", type: "Bill"))
        try store.save(Self.rule("Other", profile: Self.work))
        #expect(try store.rules(profileID: Self.home).map(\.documentType) == ["Bill", "Invoice", "Statement"])
        #expect(try store.rules(profileID: nil).count == 4)
        #expect(try store.rules(profileID: Self.work).map(\.issuer) == ["Other"])
    }

    @Test func onlyActiveRulesOfTheProfileMatch() throws {
        let (store, _) = try Self.store()
        let on = Self.rule("Acme")
        let off = Self.rule("Beta")
        let gone = Self.rule("Gamma", category: Self.taxes)
        try [on, off, gone, Self.rule("Other", profile: Self.work)].forEach(store.save)
        try store.setState(.off, id: off.id)
        try store.suspendRules(categoryID: Self.taxes)
        #expect(try store.activeRules(profileID: Self.home).map(\.id) == [on.id])
        #expect(try store.rule(id: gone.id)?.state == .suspended)
    }

    @Test func assignCategoryMakesASuspendedRuleActive() throws {
        let (store, _) = try Self.store()
        let rule = Self.rule("Gamma", category: Self.taxes)
        try store.save(rule)
        try store.suspendRules(categoryID: Self.taxes)
        try store.assignCategory(Self.banks, id: rule.id, now: Date(timeIntervalSince1970: 300))
        let saved = try #require(try store.rule(id: rule.id))
        #expect(saved.state == .active)
        #expect(saved.categoryID == Self.banks)
        #expect(saved.updatedAt == 300)
    }

    /// A rule suspended by a folder removal is active again when the model files the same issuer and type.
    @Test func aSuspendedRuleLearnedAgainIsActive() throws {
        let (store, _) = try Self.store()
        let rule = Self.rule("Gamma", category: Self.taxes)
        try store.save(rule)
        try store.suspendRules(categoryID: Self.taxes)
        try store.save(Self.rule("Gamma", category: Self.banks, time: 300))
        let saved = try #require(try store.rule(id: rule.id))
        #expect(saved.state == .active)
        #expect(saved.categoryID == Self.banks)
    }

    @Test func aDeletedRuleCanBeLearnedAgain() throws {
        let (store, _) = try Self.store()
        let rule = Self.rule("Acme")
        try store.save(rule)
        try store.delete(id: rule.id)
        #expect(try store.rules(profileID: nil).isEmpty)
        let again = Self.rule("Acme")
        try store.save(again)
        #expect(try store.rules(profileID: nil).map(\.id) == [again.id])
    }

    @Test func recordFilingChangesOnlyTheCount() throws {
        let (store, _) = try Self.store()
        let rule = Self.rule("Acme")
        try store.save(rule)
        try store.recordFiling(id: rule.id)
        try store.recordFiling(id: rule.id)
        var expected = rule
        expected.filedCount = 2
        #expect(try store.rule(id: rule.id) == expected)
    }
}
