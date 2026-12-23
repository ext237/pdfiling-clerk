# CLERK-003-T01-SUB2: Ollama client

**Status:** Ready
**Parent:** [CLERK-003-T01](CLERK-003-T01-offline-mode-and-model-settings.md)
**Files:** `ClerkKit/Sources/ClerkClassify/OllamaClient.swift`
**Tests:** `installedModelsAreListedByName`, `checkConnectionTestsTheSelectedModel`, `missingModelAndStoppedOllamaGiveReasons`

## Goal

`OllamaClient` lists the installed models of an Ollama server and tests one model. Each failure is an `OllamaError`.

## Current state

`OllamaClient.swift` has `OllamaError` (cases `notRunning(address:)`, `modelNotInstalled(_:)`, `badResponse(status:)`, and a stub `message`) and `OllamaClient` (`address`, `session`, `init`, and stubs `installedModels()` and `checkConnection(model:)`). Keep the names, the signatures and the doc comments.

## Changes

1. `message`: for `notRunning(let address)` return `"Ollama is not running at \(address). Start Ollama, then select Check Connection."`. For `modelNotInstalled(let name)` return `"The model \(name) is not installed in Ollama."`. For `badResponse(let status)` return `"Ollama gave an unexpected answer (status \(status))."`.
2. `private func send(_ request: URLRequest, model: String?) async throws -> Data`:
    1. `let (data, response) = try await session.data(for: request)`. When it throws a `URLError`, throw `.notRunning(address: address.absoluteString)`. Throw any other error as it is.
    2. `let status = (response as? HTTPURLResponse)?.statusCode ?? 0`.
    3. When `status == 404` and `model` is not nil, throw `.modelNotInstalled(model)`. When `status` is not 200, throw `.badResponse(status: status)`. Return `data`.
3. `installedModels()`: a GET request to `address.appendingPathComponent("api/tags")`, with `timeoutInterval = 5`. Decode the data with `JSONDecoder` into a private `struct Tags: Decodable { let models: [Model] }` with `struct Model: Decodable { let name: String }`. A decoding error throws `.badResponse(status: 200)`. Return the names, sorted.
4. `checkConnection(model:)`: a POST request to `address.appendingPathComponent("api/generate")`, with `timeoutInterval = 120`, the header `Content-Type: application/json`, and the body `JSONSerialization` of `["model": model, "prompt": "Reply with OK.", "stream": false, "options": ["num_predict": 1]]`. Call `send(request, model: model)` and ignore the data.

## Done when

The three tests in `OllamaClientTests` pass, and no test that passed before fails.
