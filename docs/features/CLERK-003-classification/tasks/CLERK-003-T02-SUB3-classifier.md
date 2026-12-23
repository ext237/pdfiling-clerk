# CLERK-003-T02-SUB3: Classifier and Ollama chat

**Status:** Ready
**Parent:** [CLERK-003-T02](CLERK-003-T02-request-and-result-validation.md)
**Files:** `ClerkKit/Sources/ClerkClassify/Classifier.swift`, `ClerkKit/Sources/ClerkClassify/OllamaClient.swift`
**Tests:** `modelAnswerBecomesValidatedResult`, `badAnswersAreInvalidResults`, `modelFailuresAreThrown`, `chatSendsTheRequestAndReturnsTheAnswer`

## Goal

`Classifier.classify(...)` sends one request to a `ModelClient`, and returns the validated result or `invalidResult`. `OllamaClient.chat(model:request:)` sends a request to Ollama.

## Current state

- `Classifier.swift` has `ModelClient`, `OllamaModelClient`, `ClassificationOutcome` and `Classifier`, with stubs. Keep the names, the signatures and the doc comments.
- `OllamaClient.swift` works. It has a private `send(_ request: URLRequest, model: String?) async throws -> Data`, and a stub `chat(model:request:)`. Change only `chat`, and add `private` helpers.
- `ClassificationRequest.build(sampleText:categoryNames:entityNames:documentTypes:) -> ModelRequest` and `ResultValidation.validate(_:categories:filingDate:timeZone:) -> ResultCheck` (same module) work.
- `ClassificationResult` (module `ClerkModel`) has the init with all 9 fields.

## Changes

1. `OllamaClient.chat(model:request:)`:
    1. A POST request to `address.appendingPathComponent("api/chat")`, with `timeoutInterval = 300` and the header `Content-Type: application/json`.
    2. The body is `JSONSerialization` of `["model": model, "stream": false, "messages": [["role": "system", "content": request.instructions], ["role": "user", "content": request.input]], "format": schemaObject, "options": ["temperature": 0]]`. `schemaObject` is `JSONSerialization.jsonObject(with: request.schema)`. When that throws, throw `OllamaError.badResponse(status: 0)`.
    3. `let data = try await send(urlRequest, model: model)`. Decode a private `struct ChatAnswer: Decodable { let message: Message }` with `struct Message: Decodable { let content: String }`. A decoding error throws `.badResponse(status: 200)`. Return `message.content`.
2. `OllamaModelClient`: `providerAndModel` is `"ollama/" + model`. `answer(_:)` returns `try await client.chat(model: model, request: request)`.
3. `Classifier.classify(...)`:
    1. `categoryNames`: the names of the categories with `checked == true` and `removed == false`, in list order.
    2. `let request = ClassificationRequest.build(sampleText:categoryNames:entityNames:documentTypes:)`.
    3. `let text = try await client.answer(request)`. Errors of the client are thrown as they are.
    4. Decode `Data(text.utf8)` with `JSONDecoder` into a private `struct ModelAnswer: Decodable` with the 8 answer fields (`document_date`, `date_precision`, `date_evidence`, `entity`, `document_type`, `category`, `filing_reason`, `tags`; use `CodingKeys`; the 4 optional fields are `String?`; `date_precision` is `DatePrecision`). A decoding error returns `.invalidResult(reason: "The answer is not a valid result.")`.
    5. Make a `ClassificationResult` from the answer, with `providerAndModel: client.providerAndModel`.
    6. `ResultValidation.validate(result, categories: categories, filingDate: filingDate, timeZone: timeZone)`. `.valid(let checked, let isNew)` returns `.classified(checked, newCategory: isNew)`. `.invalid(let reason)` returns `.invalidResult(reason: reason)`.

## Done when

The four tests pass, and no test that passed before fails.
