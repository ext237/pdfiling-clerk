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
        switch self {
        case .notRunning(let address):
            return "Ollama is not running at \(address). Start Ollama, then select Check Connection."
        case .modelNotInstalled(let name):
            return "The model \(name) is not installed in Ollama."
        case .badResponse(let status):
            return "Ollama gave an unexpected answer (status \(status))."
        }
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
        let request = URLRequest(
            url: address.appendingPathComponent("api/tags"),
            timeoutInterval: 5
        )

        let data = try await send(request, model: nil)

        struct Tags: Decodable {
            let models: [Model]
        }

        struct Model: Decodable {
            let name: String
        }

        do {
            let tags = try JSONDecoder().decode(Tags.self, from: data)
            return tags.models.map { $0.name }.sorted()
        } catch {
            throw OllamaError.badResponse(status: 200)
        }
    }

    /// Sends a short request to `model`. Returns when the model answers.
    public func checkConnection(model: String) async throws {
        let url = address.appendingPathComponent("api/generate")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": model,
            "prompt": "Reply with OK.",
            "stream": false,
            "options": ["num_predict": 1]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        _ = try await send(request, model: model)
    }

    /// Loads `model` into memory without asking it anything, so the first PDF does not wait for the load.
    public func loadModel(_ model: String) async throws {
        try await generate(["model": model], model: model)
    }

    /// Asks Ollama to release `model` from memory now, instead of after its idle time.
    public func unloadModel(_ model: String) async throws {
        try await generate(["model": model, "keep_alive": 0], model: model)
    }

    private func generate(_ body: [String: Any], model: String) async throws {
        var request = URLRequest(url: address.appendingPathComponent("api/generate"))
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        _ = try await send(request, model: model)
    }

    private func send(_ request: URLRequest, model: String?) async throws -> Data {
        do {
            let (data, response) = try await session.data(for: request, delegate: NoRedirects())
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0

            if status == 404, let model = model {
                throw OllamaError.modelNotInstalled(model)
            }

            if status != 200 {
                throw OllamaError.badResponse(status: status)
            }

            return data
        } catch is URLError {
            throw OllamaError.notRunning(address: address.absoluteString)
        } catch {
            throw error
        }
    }

    /// Sends `request` to `model` with `/api/chat`, and returns the text of the answer.
    public func chat(model: String, request: ModelRequest) async throws -> String {
        let url = address.appendingPathComponent("api/chat")
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval = 120
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // The schema bytes go into the body as they are: JSONSerialization does not keep key order,
        // and the model writes the answer fields in the order of the schema.
        guard (try? JSONSerialization.jsonObject(with: request.schema)) is [String: Any] else {
            throw OllamaError.badResponse(status: 0)
        }

        let body: [String: Any] = [
            "model": model,
            "stream": false,
            "messages": [
                ["role": "system", "content": request.instructions],
                ["role": "user", "content": request.input]
            ],
            "options": ["temperature": 0]
        ]

        var bodyData = try JSONSerialization.data(withJSONObject: body)
        bodyData.removeLast()  // the closing brace
        bodyData.append(Data(#","format":"#.utf8))
        bodyData.append(request.schema)
        bodyData.append(Data("}".utf8))
        urlRequest.httpBody = bodyData

        let data = try await send(urlRequest, model: model)

        struct ChatAnswer: Decodable {
            let message: Message
        }

        struct Message: Decodable {
            let content: String
        }

        do {
            let answer = try JSONDecoder().decode(ChatAnswer.self, from: data)
            return answer.message.content
        } catch {
            throw OllamaError.badResponse(status: 200)
        }
    }

}

/// Refuses each HTTP redirect, so no request leaves the checked loopback address (CLERK-003-R03).
/// A refused redirect gives its 3xx response, which `send` reports as `badResponse`.
private final class NoRedirects: NSObject, URLSessionTaskDelegate, Sendable {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest
    ) async -> URLRequest? {
        nil
    }
}
