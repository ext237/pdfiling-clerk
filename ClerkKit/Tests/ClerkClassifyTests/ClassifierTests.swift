// needs: swift
// run: swift test --package-path ClerkKit --filter ClassifierTests
//
// Acceptance tests of CLERK-003-T02-SUB3. Protected: the developer does not change this file.
// Covers CLERK-003-R13, CLERK-003-R14, CLERK-003-R17, CLERK-003-R33, CLERK-007-R05. Uses a mock model client.

import ClerkClassify
import ClerkModel
import Foundation
import Testing

@Suite struct ClassifierTests {

    private static let utc = TimeZone(identifier: "UTC") ?? .current
    // 2026-12-22T12:00:00Z
    private static let filingDate = Date(timeIntervalSince1970: 1_797_940_800)
    private static let profileID = UUID()
    private static let categories = [
        FilingCategory(id: UUID(), profileID: profileID, name: "Banks", checked: true, removed: false, source: .starter),
        FilingCategory(id: UUID(), profileID: profileID, name: "Water", checked: false, removed: false, source: .starter),
        FilingCategory(id: UUID(), profileID: profileID, name: "Gas", checked: true, removed: true, source: .starter),
    ]

    private static let goodAnswer = """
        {"document_date":"2026-12-20","date_precision":"day","date_evidence":"Statement date: December 20, 2026",
        "entity":"Chase Bank","document_type":"Statement","category":"bank documents",
        "filing_reason":"A monthly bank statement.","tags":["statement"]}
        """

    private static func classify(_ answer: String, client: MockModelClient? = nil) async throws -> ClassificationOutcome {
        let mock = client ?? MockModelClient(answer: answer)
        return try await Classifier(client: mock).classify(
            sampleText: "Chase Bank statement", categories: categories, entityNames: ["Chase Bank"],
            documentTypes: ["Statement"], filingDate: filingDate, timeZone: utc)
    }

    @Test func modelAnswerBecomesValidatedResult() async throws {
        let mock = MockModelClient(answer: Self.goodAnswer)

        let outcome = try await Self.classify(Self.goodAnswer, client: mock)

        let expected = ClassificationResult(
            documentDate: "2026-12-20", datePrecision: .day, dateEvidence: "Statement date: December 20, 2026",
            entity: "Chase Bank", documentType: "Statement", category: "Banks",
            filingReason: "A monthly bank statement.", tags: ["statement"], providerAndModel: "mock/model")
        #expect(outcome == .classified(expected, newCategory: false))
        let request = try #require(mock.requests.first)
        #expect(mock.requests.count == 1)
        #expect(request == ClassificationRequest.build(
            sampleText: "Chase Bank statement", categoryNames: ["Banks"], entityNames: ["Chase Bank"],
            documentTypes: ["Statement"], unavailableNames: ["Water"]))
    }

    /// The listed folder of the answer wins; with none, the subject is a new folder; with neither, it is invalid.
    @Test func listedFolderElseSubject() async throws {
        let base = Self.goodAnswer.replacingOccurrences(of: #""category":"bank documents","#, with: "")
        let listed = base.replacingOccurrences(of: "{", with: #"{"subject":"Banking","listed_category":"Banks","#)
        let none = base.replacingOccurrences(of: "{", with: #"{"subject":"Vehicles","listed_category":null,"#)
        let empty = base.replacingOccurrences(of: "{", with: #"{"subject":" ","listed_category":null,"#)

        guard case .classified(let first, false) = try await Self.classify(listed) else {
            Issue.record("Expected the listed folder")
            return
        }
        #expect(first.category == "Banks")
        guard case .classified(let second, true) = try await Self.classify(none) else {
            Issue.record("Expected a new folder")
            return
        }
        #expect(second.category == "Vehicles")
        guard case .invalidResult = try await Self.classify(empty) else {
            Issue.record("Expected an invalid result")
            return
        }
    }

    @Test func badAnswersAreInvalidResults() async throws {
        let answers = [
            "not json",
            "",
            #"{"category":"Banks"}"#,
            Self.goodAnswer.replacingOccurrences(of: "bank documents", with: "../outside"),
            Self.goodAnswer.replacingOccurrences(of: "bank documents", with: "Water"),
            Self.goodAnswer.replacingOccurrences(of: "bank documents", with: "Gas"),
            Self.goodAnswer.replacingOccurrences(of: "\"day\"", with: "\"week\""),
        ]
        for answer in answers {
            let outcome = try await Self.classify(answer)
            guard case .invalidResult(let reason) = outcome else {
                Issue.record("Expected invalidResult for \(answer), got \(outcome)")
                continue
            }
            #expect(!reason.isEmpty)
            #expect(!reason.contains("outside"))
        }
    }

    @Test func modelFailuresAreThrown() async {
        let mock = MockModelClient(answer: "", error: OllamaError.notRunning(address: "http://localhost:11434"))
        await #expect(throws: OllamaError.notRunning(address: "http://localhost:11434")) {
            _ = try await Self.classify("", client: mock)
        }
    }
}

/// Answers each request with a fixed text, or throws a fixed error. Records each request.
final class MockModelClient: ModelClient, @unchecked Sendable {
    private let lock = NSLock()
    private let text: String
    private let error: (any Error)?
    private var sent: [ModelRequest] = []

    init(answer: String, error: (any Error)? = nil) {
        text = answer
        self.error = error
    }

    var providerAndModel: String { "mock/model" }

    var requests: [ModelRequest] { lock.withLock { sent } }

    func answer(_ request: ModelRequest) async throws -> String {
        lock.withLock { sent.append(request) }
        if let error { throw error }
        return text
    }
}
