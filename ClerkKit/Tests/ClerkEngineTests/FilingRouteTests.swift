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
        #expect(locked.place == .reserved("Password Protected"))
        #expect(locked.outcome == .passwordProtected)

        for preparation in [TextPreparationResult.unreadable, .tooManyOcrPages] {
            let decision = FilingRoute.decide(preparation: preparation, classification: nil)
            #expect(decision.place == .reserved("Needs Review"))
            #expect(decision.outcome == .needsReview)
            #expect(!decision.reason.isEmpty)
        }
        let missing = FilingRoute.decide(preparation: Self.ready, classification: nil)
        #expect(missing.place == .reserved("Needs Review"))
    }

    // Owner, 2026-12-24: a PDF needs review only when the model found none of the date, issuer and type.
    @Test func partResultsAreFiled() {
        let results = [
            Self.result(date: nil, precision: .none),
            Self.result(entity: nil),
            Self.result(type: nil),
            Self.result(entity: "..."),
            Self.result(date: nil, precision: .none, entity: nil),
            Self.result(date: nil, precision: .none, type: nil),
        ]
        for result in results {
            let decision = Self.decide(.classified(result, newCategory: false))
            #expect(decision.place == .category("Banks"), "\(result)")
            #expect(decision.outcome == .filed)
        }
    }

    @Test func incompleteOrInvalidResultsNeedReview() {
        let outcomes: [ClassificationOutcome] = [
            .invalidResult(reason: "category"),
            .classified(Self.result(date: nil, precision: .none, entity: nil, type: nil), newCategory: false),
            .classified(Self.result(date: "2021", precision: .none, entity: " ", type: "..."), newCategory: false),
        ]
        var reasons: Set<String> = []
        for outcome in outcomes {
            let decision = Self.decide(outcome)
            #expect(decision.place == .reserved("Needs Review"), "\(outcome)")
            #expect(decision.outcome == .needsReview)
            #expect(!decision.reason.isEmpty)
            #expect(!decision.reason.contains("Citizens"))
            reasons.insert(decision.reason)
        }
        #expect(reasons.count == 2)
    }
}
