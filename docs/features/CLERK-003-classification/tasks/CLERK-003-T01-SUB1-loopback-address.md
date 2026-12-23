# CLERK-003-T01-SUB1: Loopback address check

**Status:** Ready
**Parent:** [CLERK-003-T01](CLERK-003-T01-offline-mode-and-model-settings.md)
**Files:** `ClerkKit/Sources/ClerkClassify/OllamaAddress.swift`
**Tests:** `acceptsLoopbackAddresses`, `refusesOtherAddresses`

## Goal

`OllamaAddress.check(_ text: String) -> URL?` returns the URL when `text` is an allowed Ollama address, and nil otherwise.

## Current state

`OllamaAddress.swift` has `defaultAddress` and a stub `check` that returns nil. Keep the names and the doc comments.

## Changes

`check(_:)` returns nil unless all of these are true, in this order:

1. `URLComponents(string: text)` is not nil. Do not trim `text`: a space makes it invalid.
2. The scheme, lowercased, is `http` or `https`.
3. `user` and `password` are nil.
4. The host, lowercased and without `[` and `]`, is `localhost`, `127.0.0.1` or `::1`.
5. The path is `""` or `"/"`.
6. `query` and `fragment` are nil.
7. `components.url` is not nil. Return it.

## Example

`"http://[::1]:11434"` gives a URL. `"http://localhost.example.com:11434"`, `"http://user@localhost:11434"` and `"http://localhost:11434/api"` give nil.

## Done when

The tests `acceptsLoopbackAddresses` and `refusesOtherAddresses` pass, and no test that passed before fails.
