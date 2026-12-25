// needs: swift
// run: swift test --package-path ClerkKit --filter NewProfileTests
//
// Owner, 2026-12-24: a new profile is made in the Settings page with its Sort with choice and model,
// and Start turns on again when Settings closes if it was on. No test sends a request to Ollama.

import ClerkApp
import ClerkModel
import Foundation
import Testing

@MainActor
@Suite struct NewProfileTests {

    private static func folder(_ root: URL, _ path: String) throws -> URL {
        let url = root.appendingPathComponent(path, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func aCompleteDraftMakesAProfileWithItsSortChoiceAndModel() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("NewProfileTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let model = SettingsModel(containerURL: try Self.folder(root, "Container"), listModels: { _ in ["qwen3:8b"] })
        await model.load()

        await model.refreshModelsForNewProfile()
        #expect(model.installedModels == ["qwen3:8b"])

        var draft = NewProfileDraft()
        draft.name = "Home"
        draft.ingest = try Self.folder(root, "In")
        draft.archive = try Self.folder(root, "Archive")
        #expect(await model.addProfile(draft) == nil)
        #expect(model.profiles.isEmpty)

        draft.mode = .offline
        draft.ollamaModel = "qwen3:8b"
        let made = try #require(await model.addProfile(draft))
        let profile = try #require(model.profiles.first { $0.profileID == made })
        #expect(profile.name == "Home")
        #expect(profile.ownSettings.mode == .offline)
        #expect(profile.ownSettings.ollamaModel == "qwen3:8b")
    }

    @Test func rulesOnlyKeepsNoModel() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("NewProfileTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let model = SettingsModel(containerURL: try Self.folder(root, "Container"), listModels: { _ in [] })
        await model.load()
        var draft = NewProfileDraft()
        draft.name = "Work"
        draft.ingest = try Self.folder(root, "In")
        draft.archive = try Self.folder(root, "Archive")
        draft.mode = .localRules
        draft.ollamaModel = "left over"

        let made = try #require(await model.addProfile(draft))
        let profile = try #require(model.profiles.first { $0.profileID == made })
        #expect(profile.ownSettings.mode == .localRules)
        #expect(profile.ownSettings.ollamaModel == nil)
    }

    private static func waitUntilOff(_ model: AppModel) async {
        for _ in 0..<200 where model.isOn {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    @Test func closingSettingsTurnsStartOnWhenItWasOn() async {
        let engine = FakeRunEngine(plan: RunPlan(waiting: 0, banner: nil), events: [], cause: .paused)
        let model = AppModel(engine: engine)

        model.setStart(true)
        model.settingsOpened()
        #expect(model.isPausing)
        model.settingsClosed()
        #expect(model.isOn)
        #expect(model.isRestarting)
        // The fake engine's second run ends at once, so Start turns off after it.
        await Self.waitUntilOff(model)

        #expect(engine.runCount == 2)
    }

    @Test func closingSettingsLeavesStartOffWhenItWasOff() async {
        let engine = FakeRunEngine(plan: RunPlan(waiting: 0, banner: nil), events: [], cause: .paused)
        let model = AppModel(engine: engine)

        model.settingsOpened()
        model.settingsClosed()
        try? await Task.sleep(for: .milliseconds(50))

        #expect(!model.isOn)
        #expect(engine.runCount == 0)
    }
}

/// The compression settings of a profile. CLERK-014-T02.
@MainActor
@Suite struct CompressionSettingsTests {

    @Test func aNewProfileHasTheDefaultsAndSavesAChange() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("CompressionSettingsTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let container = root.appendingPathComponent("Container")
        try FileManager.default.createDirectory(at: container, withIntermediateDirectories: true)
        let model = SettingsModel(containerURL: container, listModels: { _ in [] })
        await model.load()
        var draft = NewProfileDraft()
        draft.name = "Home"
        draft.ingest = root.appendingPathComponent("In")
        draft.archive = root.appendingPathComponent("Archive")
        try FileManager.default.createDirectory(at: try #require(draft.ingest), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: try #require(draft.archive), withIntermediateDirectories: true)
        draft.mode = .localRules
        let made = try #require(await model.addProfile(draft))

        let first = try #require(model.profiles.first { $0.profileID == made })
        #expect(first.ownSettings.compressionSettings == .defaults)
        #expect(CompressionSettings.defaults.lossless && CompressionSettings.defaults.searchable)
        #expect(!CompressionSettings.defaults.compressImages && CompressionSettings.defaults.original == .trash)

        var changed = CompressionSettings.defaults
        changed.compressImages = true
        changed.level = .small
        changed.original = .keepCopy
        await model.setCompression(made, changed)
        #expect(model.profiles.first { $0.profileID == made }?.ownSettings.compressionSettings == changed)
    }

    @Test func theCompressionPageBuildsItsBody() {
        let model = SettingsModel(
            containerURL: FileManager.default.temporaryDirectory.appendingPathComponent("CompressionView-\(UUID().uuidString)"),
            listModels: { _ in [] })
        _ = CompressionView(model: model).body
    }
}
