import Foundation

/// Why a request to Ollama failed.
public enum OllamaError: Error, Equatable, Sendable {
    /// Ollama does not answer at the address.
    case notRunning(address: String)
    /// Ollama answered 404 for the model.
    case modelNotInstalled(String)
    /// Ollama answered with another status code, or with data that is not the expected JSON.
    case badResponse(status: Int)

    /// The message that the app shows for the failure. CLERK-003-R25.
    public var message: String {
        ""
    }
}

/// Talks to one Ollama server. CLERK-003-R02, R04, R05.
public struct OllamaClient: Sendable {
    /// The address of the Ollama server.
    public let address: URL
    private let session: URLSession

    /// Makes a client for the server at `address`.
    public init(address: URL, session: URLSession = .shared) {
        self.address = address
        self.session = session
    }

    /// Returns the names of the installed models, sorted.
    public func installedModels() async throws -> [String] {
        []
    }

    /// Sends a short request to `model`. Returns when the model answers.
    public func checkConnection(model: String) async throws {
    }
}
