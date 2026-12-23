# CLERK-013-T01: Status line

**Status:** Ready
**Feature:** [CLERK-013](../CLERK-013-FEATURE.md)
**Covers:** CLERK-013-R03, CLERK-013-R04
**Files:** `ClerkKit/Sources/ClerkApp/OllamaStatus.swift`
**Tests:** `OllamaStatusTests`

## Goal

`OllamaStatus.line` gives the one status line of Settings > Model.

## Current state

- `OllamaStatus.swift` has `notLocal` and a stub `line(address:models:selected:)` that returns `""`. Keep the names, the signature and the doc comments.

## Changes

1. When `models` is nil, return `"Ollama is not running at \(address). Install it from ollama.com or start it, then select Refresh."`. Nothing more is added.
2. When `models` is empty, the line is `"Ollama is running, but no model is installed. Install one with Ollama, then select Refresh."`.
3. Else the line is `"Ollama is running. 1 model is installed."` for one model, and `"Ollama is running. \(count) models are installed."` for more.
4. For steps 2 and 3: when `selected` is not nil and `models` does not contain it, add `" \(selected) is not installed at this address."` to the end.
5. Return the line.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `OllamaStatusTests` pass, and no test that passed before fails.
