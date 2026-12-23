// needs: swift
// run: swift test --package-path ClerkKit --filter FilingRouteTests
//
// Acceptance tests of CLERK-004-T07. Protected: the developer does not change this file.
// Covers CLERK-004-R13, CLERK-004-R14 (the place; the folder work is CLERK-004-T08).

import ClerkClassify
import ClerkEngine
import ClerkModel
import ClerkText
import Testing

@Suite struct FilingRouteTests {

    private static let page = PageText(pageNumber: 1, text: "Statement", textSource: .embedded)
    private static let ready = TextPreparationResult.textReady(pages: [page], sample: [page])

    private static func result(
        date: String? = "2021-03-31",
        precision: DatePrecision = .day,
        entity: String? = "Citizens Bank",
        type: String? = "Statement"
    ) -> ClassificationResult {
        ClassificationResult(
            documentDate: date, datePrecision: precision, dateEvidence: "March 31, 2021", entity: entity,
            documentType: type, category: "Banks", filingReason: "A monthly bank statement.", tags: [],
            providerAndModel: "ollama/qwen3:8b")
    }

    private static func decide(_ classification: ClassificationOutcome?) -> FilingDecision {
        FilingRoute.decide(preparation: ready, classification: classification)
    }

    @Test func validResultGoesToItsCategory() {
        let decision = Self.decide(.classified(Self.result(), newCategory: false))
        #expect(decision == FilingDecision(place: .category("Banks"), outcome: .filed, reason: "A monthly bank statement."))
    }

    @Test func textProblemsGoToTheirReservedFolder() {
        let locked = FilingRoute.decide(preparation: .passwordProtected, classification: nil)
        #expect(locked.place == .reserved("password-protected"))
        #expect(locked.outcome == .passwordProtected)

        for preparation in [TextPreparationResult.unreadable, .tooManyOcrPages] {
            let decision = FilingRoute.decide(preparation: preparation, classification: nil)
            #expect(decision.place == .reserved("needs-review"))
            #expect(decision.outcome == .needsReview)
            #expect(!decision.reason.isEmpty)
        }
        let missing = FilingRoute.decide(preparation: Self.ready, classification: nil)
        #expect(missing.place == .reserved("needs-review"))
    }

    @Test func incompleteOrInvalidResultsNeedReview() {
        let outcomes: [ClassificationOutcome] = [
            .invalidResult(reason: "category"),
            .classified(Self.result(date: nil, precision: .none), newCategory: false),
            .classified(Self.result(entity: nil), newCategory: false),
            .classified(Self.result(type: nil), newCategory: false),
            .classified(Self.result(entity: "..."), newCategory: false),
        ]
        var reasons: Set<String> = []
        for outcome in outcomes {
            let decision = Self.decide(outcome)
            #expect(decision.place == .reserved("needs-review"), "\(outcome)")
            #expect(decision.outcome == .needsReview)
            #expect(!decision.reason.isEmpty)
            #expect(!decision.reason.contains("Citizens"))
            reasons.insert(decision.reason)
        }
        #expect(reasons.count == outcomes.count)
    }
}
