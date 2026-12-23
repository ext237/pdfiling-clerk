# CLERK-003-T01: Offline mode and model settings

**Status:** Ready
**Feature:** [CLERK-003](../CLERK-003-FEATURE.md)
**Covers:** CLERK-003-R01, CLERK-003-R02, CLERK-003-R03, CLERK-003-R04, CLERK-003-R05, CLERK-003-R25, CLERK-003-S05 (Ollama part)
**Subtasks:** [SUB1](CLERK-003-T01-SUB1-loopback-address.md) (address check), [SUB2](CLERK-003-T01-SUB2-ollama-client.md) (Ollama client)

## Goal

`ClerkClassify` checks that `ollama_address` is a loopback address, lists the installed Ollama models, and tests the selected model. The settings screen that shows these, with the keyboard and VoiceOver (CLERK-003-R24), builds with the profile settings screen (CLERK-001-T09).

## Setup (supervisor, done before the subtasks)

- `Package.swift` has the library and target `ClerkClassify` (depends on `ClerkModel`) and the test target `ClerkClassifyTests`.
- `ProfileSettings` has `ollamaModel: String?` (JSON key `ollama_model`). `ClassificationMode` already gives R01.
- Stubs: `OllamaAddress.swift` and `OllamaClient.swift`. Tests: `OllamaAddressTests.swift` and `OllamaClientTests.swift`.

## Done when

Both subtasks are Done.
