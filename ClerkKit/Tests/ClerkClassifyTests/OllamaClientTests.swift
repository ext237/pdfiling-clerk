// needs: swift
// run: swift test --package-path ClerkKit --filter OllamaClientTests
//
// Acceptance tests of CLERK-003-T01-SUB2. Protected: the developer does not change this file.
// Covers CLERK-003-R02, CLERK-003-R04, CLERK-003-R05, CLERK-003-R20, CLERK-003-R25.
// No test opens a network connection: StubURLProtocol answers each request.

import ClerkClassify
import Foundation
import Testing

@Suite(.serialized) struct OllamaClientTests {

    private let address = URL(string: "http://localhost:11434")!  // swiftlint:disable:this force_unwrapping

    @Test func installedModelsAreListedByName() async throws {
        let json = #"{"models":[{"name":"qwen3:8b","size":1},{"name":"llama3.2:3b","size":2}]}"#
        StubURLProtocol.answer(status: 200, body: json)

        let models = try await OllamaClient(address: address, session: StubURLProtocol.session).installedModels()

        #expect(models == ["llama3.2:3b", "qwen3:8b"])
        let request = try #require(StubURLProtocol.lastRequest)
        #expect(request.httpMethod == "GET")
        #expect(request.url?.absoluteString == "http://localhost:11434/api/tags")
    }

    @Test func checkConnectionTestsTheSelectedModel() async throws {
        StubURLProtocol.answer(status: 200, body: #"{"model":"qwen3:8b","response":"OK","done":true}"#)

        try await OllamaClient(address: address, session: StubURLProtocol.session).checkConnection(model: "qwen3:8b")

        let request = try #require(StubURLProtocol.lastRequest)
        #expect(request.httpMethod == "POST")
        #expect(request.url?.absoluteString == "http://localhost:11434/api/generate")
        let body = try #require(StubURLProtocol.lastBody)
        let object = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(object["model"] as? String == "qwen3:8b")
        #expect(object["stream"] as? Bool == false)
    }

    @Test func missingModelAndStoppedOllamaGiveReasons() async throws {
        let client = OllamaClient(address: address, session: StubURLProtocol.session)

        StubURLProtocol.answer(status: 404, body: #"{"error":"model 'gone' not found"}"#)
        await #expect(throws: OllamaError.modelNotInstalled("gone")) {
            try await client.checkConnection(model: "gone")
        }

        StubURLProtocol.answer(status: 500, body: "")
        await #expect(throws: OllamaError.badResponse(status: 500)) {
            try await client.installedModels()
        }

        StubURLProtocol.answer(status: 200, body: "not json")
        await #expect(throws: OllamaError.badResponse(status: 200)) {
            try await client.installedModels()
        }

        StubURLProtocol.fail(URLError(.cannotConnectToHost))
        await #expect(throws: OllamaError.notRunning(address: "http://localhost:11434")) {
            try await client.installedModels()
        }
        await #expect(throws: OllamaError.notRunning(address: "http://localhost:11434")) {
            try await client.checkConnection(model: "qwen3:8b")
        }
        #expect(
            OllamaError.notRunning(address: "http://localhost:11434").message
                == "Ollama is not running at http://localhost:11434. Start Ollama, then select Check Connection.")
    }

    // CLERK-003-T02-SUB3. The chat request holds the instructions, the input, and the schema.
    // CLERK-003-T05. CLERK-003-R20: a model that does not answer within 120 seconds is not available.
    @Test func chatWaitsAtMost120SecondsThenTheModelIsNotAvailable() async throws {
        StubURLProtocol.answer(status: 200, body: #"{"message":{"role":"assistant","content":"{}"}}"#)
        let request = ModelRequest(instructions: "Sort it.", input: "Document text", schema: Data(#"{"type":"object"}"#.utf8))
        let client = OllamaModelClient(
            client: OllamaClient(address: address, session: StubURLProtocol.session), model: "qwen3:8b")

        _ = try await client.answer(request)
        let sent = try #require(StubURLProtocol.lastRequest)
        #expect(sent.timeoutInterval == 120)

        StubURLProtocol.fail(URLError(.timedOut))
        await #expect(throws: OllamaError.notRunning(address: "http://localhost:11434")) {
            try await client.answer(request)
        }
    }

    // Owner hand test, 2026-12-23: the schema reaches Ollama with its field order, so the folder is chosen last.
    @Test func theSchemaIsSentWithItsFieldOrder() async throws {
        StubURLProtocol.answer(status: 200, body: #"{"message":{"role":"assistant","content":"{}"}}"#)
        let schema = Data(#"{"type":"object","properties":{"zeta":{"type":"string"},"alpha":{"type":"string"}}}"#.utf8)
        let client = OllamaClient(address: address, session: StubURLProtocol.session)

        _ = try await client.chat(model: "qwen3:8b", request: ModelRequest(instructions: "Sort it.", input: "x", schema: schema))
        let body = String(decoding: try #require(StubURLProtocol.lastBody), as: UTF8.self)

        #expect(body.contains(#""format":{"type":"object","properties":{"zeta":{"type":"string"},"alpha":{"type":"string"}}}"#))
        #expect((try JSONSerialization.jsonObject(with: Data(body.utf8))) is [String: Any])
    }

    // Milestone 1 review. CLERK-003-R03: a redirect is not followed, so no request leaves the loopback address.
    @Test func aRedirectToAnotherHostIsNotFollowed() async throws {
        StubURLProtocol.redirect(to: URL(string: "https://example.com/api/chat") ?? address)
        let request = ModelRequest(instructions: "Sort it.", input: "Document text", schema: Data(#"{"type":"object"}"#.utf8))
        let client = OllamaModelClient(
            client: OllamaClient(address: address, session: StubURLProtocol.session), model: "qwen3:8b")

        await #expect(throws: (any Error).self) {
            _ = try await client.answer(request)
        }
        #expect(StubURLProtocol.lastRequest?.url?.host == "localhost")
    }

    @Test func chatSendsTheRequestAndReturnsTheAnswer() async throws {
        let answer = #"{"model":"qwen3:8b","message":{"role":"assistant","content":"{\"category\":\"Banks\"}"},"done":true}"#
        StubURLProtocol.answer(status: 200, body: answer)
        let request = ModelRequest(instructions: "Sort it.", input: "Document text", schema: Data(#"{"type":"object"}"#.utf8))
        let client = OllamaModelClient(
            client: OllamaClient(address: address, session: StubURLProtocol.session), model: "qwen3:8b")

        let text = try await client.answer(request)

        #expect(text == #"{"category":"Banks"}"#)
        #expect(client.providerAndModel == "ollama/qwen3:8b")
        let sent = try #require(StubURLProtocol.lastRequest)
        #expect(sent.httpMethod == "POST")
        #expect(sent.url?.absoluteString == "http://localhost:11434/api/chat")
        let body = try #require(StubURLProtocol.lastBody)
        let object = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(object["model"] as? String == "qwen3:8b")
        #expect(object["stream"] as? Bool == false)
        let messages = try #require(object["messages"] as? [[String: String]])
        #expect(messages == [["role": "system", "content": "Sort it."], ["role": "user", "content": "Document text"]])
        let format = try #require(object["format"] as? [String: String])
        #expect(format == ["type": "object"])

        StubURLProtocol.answer(status: 200, body: #"{"message":{"role":"assistant"}}"#)
        await #expect(throws: OllamaError.badResponse(status: 200)) {
            try await client.answer(request)
        }
    }
}

/// Answers each request of `session` with the answer set last. Records the last request and its body.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    private enum Answer {
        case response(status: Int, body: Data)
        case failure(URLError)
        case redirect(URL)
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var answer: Answer = .response(status: 200, body: Data())
    nonisolated(unsafe) private static var request: URLRequest?
    nonisolated(unsafe) private static var body: Data?

    static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }()

    static var lastRequest: URLRequest? { lock.withLock { request } }
    static var lastBody: Data? { lock.withLock { body } }

    static func answer(status: Int, body: String) {
        lock.withLock {
            answer = .response(status: status, body: Data(body.utf8))
            request = nil
            self.body = nil
        }
    }

    static func redirect(to target: URL) {
        lock.withLock {
            answer = .redirect(target)
            request = nil
            body = nil
        }
    }

    static func fail(_ error: URLError) {
        lock.withLock {
            answer = .failure(error)
            request = nil
            body = nil
        }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let sent = Self.readBody(of: request)
        let current = Self.lock.withLock {
            Self.request = request
            Self.body = sent
            return Self.answer
        }
        switch current {
        case .failure(let error):
            client?.urlProtocol(self, didFailWithError: error)
        case .redirect(let target):
            guard let url = request.url,
                  let response = HTTPURLResponse(
                    url: url, statusCode: 307, httpVersion: nil, headerFields: ["Location": target.absoluteString])
            else { return }
            client?.urlProtocol(self, wasRedirectedTo: URLRequest(url: target), redirectResponse: response)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocolDidFinishLoading(self)
        case .response(let status, let data):
            guard let url = request.url,
                  let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            else { return }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    override func stopLoading() {}

    private static func readBody(of request: URLRequest) -> Data? {
        if let data = request.httpBody { return data }
        guard let stream = request.httpBodyStream else { return nil }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count <= 0 { break }
            data.append(buffer, count: count)
        }
        return data
    }
}
