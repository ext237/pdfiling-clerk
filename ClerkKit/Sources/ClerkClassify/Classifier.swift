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
    public var providerAndModel: String { "" }

    /// Sends `request` with `OllamaClient.chat(model:request:)`.
    public func answer(_ request: ModelRequest) async throws -> String {
        ""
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
        .invalidResult(reason: "not built")
    }
}
