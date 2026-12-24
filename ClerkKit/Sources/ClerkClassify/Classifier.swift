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
        let request = makeRequest(
            sampleText: sampleText,
            categories: categories,
            entityNames: entityNames,
            documentTypes: documentTypes
        )
        let text = try await client.answer(request)
        return classifyResponse(text, categories: categories, filingDate: filingDate, timeZone: timeZone)
    }

    /// Builds the classification request from the available category lists.
    private func makeRequest(sampleText: String, categories: [FilingCategory], entityNames: [String], documentTypes: [String]) -> ModelRequest {
        let categoryNames = categories.filter { $0.checked && !$0.removed }.map { $0.name }
        let unavailableNames = categories.filter { !$0.checked && !$0.removed }.map { $0.name }
        return ClassificationRequest.build(sampleText: sampleText, categoryNames: categoryNames, entityNames: entityNames, documentTypes: documentTypes, unavailableNames: unavailableNames)
    }

    /// Decodes and validates the model response.
    private func classifyResponse(_ text: String, categories: [FilingCategory], filingDate: Date, timeZone: TimeZone) -> ClassificationOutcome {
        guard let data = text.data(using: .utf8), let answer = try? JSONDecoder().decode(ModelAnswer.self, from: data), let category = answer.category else {
            return .invalidResult(reason: "The answer is not a valid result.")
        }
        let result = ClassificationResult(documentDate: answer.documentDate, datePrecision: answer.datePrecision, dateEvidence: answer.dateEvidence, entity: answer.entity, documentType: answer.documentType, category: category, filingReason: answer.filingReason, tags: answer.tags, providerAndModel: client.providerAndModel)
        switch ResultValidation.validate(result, categories: categories, filingDate: filingDate, timeZone: timeZone) {
        case .valid(let checked, let isNew): return .classified(checked, newCategory: isNew)
        case .invalid(let reason): return .invalidResult(reason: reason)
        }
    }
}

/// The decoded answer returned by a classification model.
private struct ModelAnswer: Decodable {
    /// The document date in the model response.
    let documentDate: String?
    /// The precision of the document date.
    let datePrecision: DatePrecision
    /// Evidence for the document date.
    let dateEvidence: String?
    /// The entity named by the model.
    let entity: String?
    /// The document type named by the model.
    let documentType: String?
    /// The folder name for the subject, made without the list.
    let subject: String?
    /// The listed folder of the same subject.
    let listedCategory: String?
    /// The folder in answers of the older format.
    let oldCategory: String?
    /// The reason for filing the document.
    let filingReason: String
    /// The tags assigned by the model.
    let tags: [String]

    /// The listed folder, else the subject as a new folder.
    var category: String? { [listedCategory, subject, oldCategory].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }.first { !$0.isEmpty } }

    /// JSON keys used by the model response.
    enum CodingKeys: String, CodingKey {
        case documentDate = "document_date", datePrecision = "date_precision", dateEvidence = "date_evidence", entity, documentType = "document_type", subject, listedCategory = "listed_category", oldCategory = "category", filingReason = "filing_reason", tags
    }
}
