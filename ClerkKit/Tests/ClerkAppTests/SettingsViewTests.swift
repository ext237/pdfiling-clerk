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

    @Test func addNeedsANameAndTwoFolders() {
        let folder = URL(fileURLWithPath: "/tmp")
        #expect(NewProfileSheet.canAdd(name: "Home", ingest: folder, archive: folder))
        #expect(!NewProfileSheet.canAdd(name: "  ", ingest: folder, archive: folder))
        #expect(!NewProfileSheet.canAdd(name: "Home", ingest: nil, archive: folder))
        #expect(!NewProfileSheet.canAdd(name: "Home", ingest: folder, archive: nil))
    }

    @Test func theSheetBuildsItsBody() {
        _ = NewProfileSheet(model: Self.model(), close: {}).body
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
