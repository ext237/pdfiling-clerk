# CLERK-003-T02-SUB2: Request builder

**Status:** Ready
**Parent:** [CLERK-003-T02](CLERK-003-T02-request-and-result-validation.md)
**Files:** `ClerkKit/Sources/ClerkClassify/ClassificationRequest.swift`
**Tests:** `inputHoldsOnlyTheSampleCategoriesAndNames`, `documentTextCannotCloseItsBlock`, `schemaNamesEachAnswerField`

## Goal

`ClassificationRequest.build(sampleText:categoryNames:entityNames:documentTypes:)` returns a `ModelRequest` with the fixed `instructions`, the input text, and the JSON schema of the answer.

## Current state

`ClassificationRequest.swift` has `ModelRequest`, and `ClassificationRequest` with `documentStart`, `documentEnd`, `instructions`, and a stub `build`. Keep the names, the signatures, `instructions` and the doc comments. Add `private static` helpers.

## Changes

1. The input is four blocks joined with `"\n\n"`:
    1. `"Categories:\n"` and the list of `categoryNames`.
    2. `"Known entity names:\n"` and the list of `entityNames`.
    3. `"Known document types:\n"` and the list of `documentTypes`.
    4. `"Document text:\n" + documentStart + "\n" + text + "\n" + documentEnd`.
    A list is one line `"- " + name` for each name, joined with `"\n"`. An empty list is the one line `"(none)"`.
2. `text` is `sampleText` with each `documentStart` and each `documentEnd` removed (`replacingOccurrences(of:with: "")`), so the document text cannot close its block.
3. The schema is a dictionary, serialized with `JSONSerialization.data(withJSONObject:options: [.sortedKeys])`:
    - `"type": "object"`, `"additionalProperties": false`, and `"required"`: the 8 field names below.
    - `"properties"`: `document_date`, `date_evidence`, `entity` and `document_type` are `["type": ["string", "null"]]`. `date_precision` is `["type": "string", "enum": ["day", "month", "year", "none"]]`. `category` and `filing_reason` are `["type": "string"]`. `tags` is `["type": "array", "items": ["type": "string"], "maxItems": 10]`.
    - When serialization throws, use `Data("{}".utf8)`.
4. Return `ModelRequest(instructions: instructions, input: input, schema: schema)`.

## Example

The test `inputHoldsOnlyTheSampleCategoriesAndNames` shows the exact input for two categories, one entity name, and no document types.

## Done when

The three tests in `ClassificationRequestTests` pass, and no test that passed before fails.
