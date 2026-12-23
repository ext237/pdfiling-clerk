// run: swift test --package-path ClerkKit --filter SettingsOllamaTests
//
// The Ollama address field and the status line. Covers CLERK-013-R01, R02, R03. No request goes to Ollama.

import ClerkApp
import Foundation
import Testing

@MainActor
@Suite struct SettingsOllamaTests {

    private static func folder(_ root: URL, _ path: String) throws -> URL {
        let url = root.appendingPathComponent(path, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func theAddressIsSavedCheckedAndShownInTheStatusLine() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("SettingsOllamaTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        // Ollama answers only at port 11500.
        let model = SettingsModel(containerURL: try Self.folder(root, "Container"), listModels: { address in
            address.port == 11500 ? ["qwen3:8b"] : nil
        })
        await model.load()
        _ = await model.addProfile(name: "Home", ingest: try Self.folder(root, "In"), archive: try Self.folder(root, "Ar"))
        let id = try #require(model.profiles.first?.profileID)

        await model.refreshModels(for: id)
        #expect(model.ollamaAddress == "http://localhost:11434")
        #expect(model.ollamaStatus?.hasPrefix("Ollama is not running at http://localhost:11434.") == true)
        #expect(model.installedModels.isEmpty)

        await model.setOllamaAddress(id, to: "  http://127.0.0.1:11500 ")
        #expect(model.profiles.first?.ownSettings.ollamaAddress == "http://127.0.0.1:11500")
        #expect(model.ollamaStatus == "Ollama is running. 1 model is installed.")
        #expect(model.installedModels == ["qwen3:8b"])

        await model.setOllamaAddress(id, to: "http://192.168.1.5:11434")
        #expect(model.ollamaStatus == OllamaStatus.notLocal)
        #expect(model.profiles.first?.ownSettings.ollamaAddress == "http://127.0.0.1:11500")
    }
}
