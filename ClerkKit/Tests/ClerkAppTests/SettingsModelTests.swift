// needs: swift
// run: swift test --package-path ClerkKit --filter SettingsModelTests
//
// Acceptance tests of CLERK-001-T09-SUB3. Protected: the developer does not change this file.
// Covers CLERK-001-R01, CLERK-001-R12, CLERK-001-R16. No test sends a request to Ollama.

import ClerkApp
import ClerkModel
import ClerkStorage
import Foundation
import Testing

@MainActor
@Suite struct SettingsModelTests {

    private struct Folders {
        let root: URL

        init() throws {
            root = FileManager.default.temporaryDirectory
                .appendingPathComponent("SettingsModelTests-\(UUID().uuidString)", isDirectory: true)
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        }

        func folder(_ path: String) throws -> URL {
            let url = root.appendingPathComponent(path, isDirectory: true)
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            return url
        }

        func remove() {
            try? FileManager.default.removeItem(at: root)
        }
    }

    private static func model(_ folders: Folders) throws -> SettingsModel {
        SettingsModel(containerURL: try folders.folder("Container"), listModels: { address in
            address.absoluteString == "http://localhost:11434" ? ["qwen3:8b", "llama3.2:3b"].sorted() : []
        })
    }

    @Test func addRenameDisableAndRemove() async throws {
        let folders = try Folders()
        defer { folders.remove() }
        let model = try Self.model(folders)
        await model.load()
        #expect(model.profiles.isEmpty)

        let added = await model.addProfile(
            name: "Home", ingest: try folders.folder("Home/In"), archive: try folders.folder("Home/Archive"))
        #expect(added)
        #expect(model.errorMessage == nil)
        let home = try #require(model.profiles.first)
        #expect(home.name == "Home")
        #expect(home.enabled)

        await model.rename(home.profileID, to: "House")
        #expect(model.profiles.first?.name == "House")

        await model.setEnabled(home.profileID, false)
        #expect(model.profiles.first?.enabled == false)

        await model.remove(home.profileID)
        #expect(model.profiles.isEmpty)

        let reloaded = try Self.model(folders)
        await reloaded.load()
        #expect(reloaded.profiles.isEmpty)
    }

    @Test func aRefusedActionSetsTheMessage() async throws {
        let folders = try Folders()
        defer { folders.remove() }
        let model = try Self.model(folders)
        await model.load()
        let inbox = try folders.folder("In")

        let added = await model.addProfile(name: "  ", ingest: inbox, archive: try folders.folder("Archive"))

        #expect(!added)
        #expect(model.errorMessage == SettingsModel.message(for: .missingFields([.name])))
        #expect(model.profiles.isEmpty)

        _ = await model.addProfile(name: "Home", ingest: inbox, archive: try folders.folder("Archive"))
        #expect(model.errorMessage == nil)
    }

    @Test func linksAndModels() async throws {
        let folders = try Folders()
        defer { folders.remove() }
        let model = try Self.model(folders)
        await model.load()
        _ = await model.addProfile(name: "Home", ingest: try folders.folder("H/In"), archive: try folders.folder("H/Ar"))
        _ = await model.addProfile(name: "Work", ingest: try folders.folder("W/In"), archive: try folders.folder("W/Ar"))
        _ = await model.addProfile(name: "Shop", ingest: try folders.folder("S/In"), archive: try folders.folder("S/Ar"))
        let ids = model.profiles.map(\.profileID)
        try #require(ids.count == 3)

        await model.setLink(ids[1], to: ids[0])
        #expect(model.profiles[1].linkedProfileID == ids[0])
        #expect(model.linkChoices(for: ids[2]).map(\.name) == ["Home"])
        #expect(model.linkChoices(for: ids[0]).map(\.name) == ["Shop"])

        await model.refreshModels(for: ids[0])
        #expect(model.installedModels == ["llama3.2:3b", "qwen3:8b"])

        await model.setModel(ids[0], to: "qwen3:8b")
        #expect(model.profiles[0].ownSettings.ollamaModel == "qwen3:8b")

        await model.setLink(ids[1], to: nil)
        #expect(model.profiles[1].linkedProfileID == nil)
    }
}
