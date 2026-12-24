import ClerkModel
import Foundation

/// A model that answers one request with the text of its answer.
public protocol ModelClient: Sendable {
    /// The provider and the model, such as `ollama/qwen3:8b`.
    var providerAndModel: String { get }
    /// Sends `request` and returns the text of the answer.
    func answer(_ request: ModelRequest) async throws -> String
}

/// An Ollama model as a `ModelClient`.
public struct OllamaModelClient: ModelClient {
    /// The client of the Ollama server.
    public let client: OllamaClient
    /// The name of the model.
    public let model: String

    /// Makes a model client for `model` on the server of `client`.
    public init(client: OllamaClient, model: String) {
        self.client = client
        self.model = model
    }

    /// `ollama/` and the model name.
    public var providerAndModel: String { "ollama/" + model }

    /// Sends `request` with `OllamaClient.chat(model:request:)`.
    public func answer(_ request: ModelRequest) async throws -> String {
        try await client.chat(model: model, request: request)
    }
}

/// The outcome of one classification.
public enum ClassificationOutcome: Equatable, Sendable {
    /// The model gave a valid result. `newCategory` is true when its category is not in the list yet.
    case classified(ClassificationResult, newCategory: Bool)
    /// The model did not give a valid result: `invalid_result`. CLERK-003-R33.
    case invalidResult(reason: String)
}

/// Classifies the text sample of one PDF with a model. CLERK-003-R13, R14, R17, R33.
public struct Classifier: Sendable {
    /// The model.
    public let client: any ModelClient

    /// Makes a classifier that uses `client`.
    public init(client: any ModelClient) {
        self.client = client
    }

    /// Sends one request, and returns the validated result or `invalidResult`.
    /// A failure of the model itself, such as `OllamaError`, is thrown.
    public func classify(
        sampleText: String,
        categories: [FilingCategory],
        entityNames: [String],
        documentTypes: [String],
        filingDate: Date,
        timeZone: TimeZone
    ) async throws -> ClassificationOutcome {
        let categoryNames = categories
            .filter { $0.checked && !$0.removed }
            .map { $0.name }
        let unavailableNames = categories
            .filter { !$0.checked && !$0.removed }
            .map { $0.name }

        let request = ClassificationRequest.build(
            sampleText: sampleText,
            categoryNames: categoryNames,
            entityNames: entityNames,
            documentTypes: documentTypes,
            unavailableNames: unavailableNames
        )

        let text = try await client.answer(request)

        struct ModelAnswer: Decodable {
            let documentDate: String?
            let datePrecision: DatePrecision
            let dateEvidence: String?
            let entity: String?
            let documentType: String?
            /// The folder name for the subject, made without the list. A new folder when no listed one fits.
            let subject: String?
            /// The listed folder of the same subject, or nil when none is.
            let listedCategory: String?
            /// The folder, in answers of the older format.
            let oldCategory: String?
            let filingReason: String
            let tags: [String]

            /// The listed folder, else the subject as a new folder.
            var category: String? {
                [listedCategory, subject, oldCategory]
                    .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .first { !$0.isEmpty }
            }

            enum CodingKeys: String, CodingKey {
                case documentDate = "document_date"
                case datePrecision = "date_precision"
                case dateEvidence = "date_evidence"
                case entity
                case documentType = "document_type"
                case subject
                case listedCategory = "listed_category"
                case oldCategory = "category"
                case filingReason = "filing_reason"
                case tags
            }
        }

        guard let data = text.data(using: .utf8) else {
            return .invalidResult(reason: "The answer is not a valid result.")
        }

        let answer: ModelAnswer
        let category: String
        do {
            answer = try JSONDecoder().decode(ModelAnswer.self, from: data)
            guard let named = answer.category else {
                return .invalidResult(reason: "The answer is not a valid result.")
            }
            category = named
        } catch {
            return .invalidResult(reason: "The answer is not a valid result.")
        }

        let result = ClassificationResult(
            documentDate: answer.documentDate,
            datePrecision: answer.datePrecision,
            dateEvidence: answer.dateEvidence,
            entity: answer.entity,
            documentType: answer.documentType,
            category: category,
            filingReason: answer.filingReason,
            tags: answer.tags,
            providerAndModel: client.providerAndModel
        )

        let validation = ResultValidation.validate(
            result,
            categories: categories,
            filingDate: filingDate,
            timeZone: timeZone
        )

        switch validation {
        case .valid(let checked, let isNew):
            return .classified(checked, newCategory: isNew)
        case .invalid(let reason):
            return .invalidResult(reason: reason)
        }
    }
}
