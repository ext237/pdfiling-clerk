// needs: swift
// run: swift test --package-path ClerkKit --filter MainWindowTests
//
// Acceptance tests of CLERK-006-T04-SUB5. Protected: the developer does not change this file.
// Covers CLERK-006-R06, CLERK-006-R07.

import ClerkApp
import ClerkEngine
import SwiftUI
import Testing

@MainActor
@Suite struct MainWindowTests {

    @Test func countsAreInTheirOrder() {
        var status = RunStatus()
        status.processed = 3
        status.filed = 1
        status.duplicates = 5
        status.needAttention = 2
        status.waiting = 4

        #expect(MainWindow.countRows(status) == [
            CountRow(label: "Processed", value: 3),
            CountRow(label: "Filed", value: 1),
            CountRow(label: "Duplicates", value: 5),
            CountRow(label: "Needs attention", value: 2),
            CountRow(label: "Waiting", value: 4),
        ])
    }

    @Test func currentLineNamesTheFileAndTheProfile() {
        var status = RunStatus()
        #expect(MainWindow.currentLine(status) == nil)

        status.currentFile = "a.pdf"
        status.currentProfile = "Home"
        #expect(MainWindow.currentLine(status) == "Current file: a.pdf (Home)")
    }

    @Test func theWindowBuildsItsBody() {
        let engine = FakeRunEngine(plan: RunPlan(waiting: 0, banner: nil), events: [], cause: .finished)
        let settings = SettingsModel(containerURL: FileManager.default.temporaryDirectory) { _ in [] }
        let window = MainWindow(model: AppModel(engine: engine), settings: settings)

        _ = window.body
    }
}
