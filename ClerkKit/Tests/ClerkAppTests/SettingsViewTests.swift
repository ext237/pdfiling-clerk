// needs: swift
// run: swift test --package-path ClerkKit --filter SettingsViewTests
//
// Acceptance tests of CLERK-001-T09-SUB4 and SUB5. Protected: the developer does not change this file.
// Covers CLERK-001-R16, CLERK-001-R19.

import ClerkApp
import ClerkModel
import Foundation
import SwiftUI
import Testing

@MainActor
@Suite struct SettingsViewTests {

    private static func model() -> SettingsModel {
        SettingsModel(
            containerURL: FileManager.default.temporaryDirectory.appendingPathComponent("SettingsViewTests-\(UUID().uuidString)"),
            listModels: { _ in [] })
    }

    // Owner, 2026-12-24: a new profile is made in the Settings page, and needs a Sort with choice and a model.
    @Test func addNeedsANameTwoFoldersAndASortChoice() {
        let folder = URL(fileURLWithPath: "/tmp")
        var draft = NewProfileDraft()
        #expect(draft.missing == ["a name", "an ingest folder", "an archive root", "a Sort with choice"])
        draft.name = "Home"
        draft.ingest = folder
        draft.archive = folder
        draft.mode = .offline
        #expect(draft.missing == ["a model"])
        #expect(draft.missingText == "To add the profile, choose a model.")
        draft.ollamaModel = "qwen3:8b"
        #expect(draft.isComplete)
        #expect(draft.missingText == nil)
        draft.ollamaModel = nil
        draft.mode = .localRules
        #expect(draft.isComplete)
        draft.name = "  "
        #expect(!draft.isComplete)
    }

    @Test func theSettingsPageBuildsItsBody() {
        _ = SettingsView(model: Self.model()).body
    }

    @Test func removeAsksAndSaysTheFilesStay() {
        #expect(SettingsView.removeQuestion("Home")
            == "Remove the profile Home? The files in its folders do not change.")
    }

    @Test func aFolderThatNeedsAccessSaysSo() {
        #expect(SettingsView.folderText(path: "/Users/a/In", access: .ready) == "/Users/a/In")
        #expect(SettingsView.folderText(path: "/Users/a/In", access: .needsFolderAccess)
            == "/Users/a/In (PDFiling Clerk cannot open this folder)")
    }

    @Test func theSettingsWindowBuildsItsBody() {
        _ = SettingsView(model: Self.model()).body
    }
}
