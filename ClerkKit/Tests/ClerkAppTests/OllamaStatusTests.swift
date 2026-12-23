// needs: swift
// run: swift test --package-path ClerkKit --filter OllamaStatusTests
//
// Acceptance tests of CLERK-013-T01. Protected: the developer does not change this file.
// Covers CLERK-013-R03, R04.

import ClerkApp
import Testing

@Suite struct OllamaStatusTests {

    @Test func noAnswerSaysOllamaIsNotRunningAndHowToFixIt() {
        #expect(OllamaStatus.line(address: "http://localhost:11434", models: nil, selected: "qwen3:8b")
            == "Ollama is not running at http://localhost:11434. Install it from ollama.com or start it, then select Refresh.")
    }

    @Test func noInstalledModelSaysHowToInstallOne() {
        #expect(OllamaStatus.line(address: "http://localhost:11434", models: [], selected: nil)
            == "Ollama is running, but no model is installed. Install one with Ollama, then select Refresh.")
    }

    @Test func installedModelsAreCounted() {
        #expect(OllamaStatus.line(address: "x", models: ["a", "b", "c"], selected: "b")
            == "Ollama is running. 3 models are installed.")
        #expect(OllamaStatus.line(address: "x", models: ["a"], selected: nil)
            == "Ollama is running. 1 model is installed.")
    }

    @Test func aSelectedModelThatIsNotInstalledIsNamed() {
        #expect(OllamaStatus.line(address: "x", models: ["a", "b"], selected: "qwen3:8b")
            == "Ollama is running. 2 models are installed. qwen3:8b is not installed at this address.")
        #expect(OllamaStatus.line(address: "x", models: [], selected: "qwen3:8b")
            == "Ollama is running, but no model is installed. Install one with Ollama, then select Refresh. qwen3:8b is not installed at this address.")
    }
}
