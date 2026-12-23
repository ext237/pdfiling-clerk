import AppKit
import ClerkApp
import SwiftUI

@main
struct PDFilingClerkApp: App {
    @State private var model = AppLaunch.makeModel()
    @State private var settingsModel = AppLaunch.makeSettingsModel()
    @State private var filingLogModel = AppLaunch.makeFilingLogModel()
    @State private var searchArchiveModel = AppLaunch.makeSearchArchiveModel()

    var body: some Scene {
        Window("PDFiling Clerk", id: "main") {
            MainWindow(model: model, settings: settingsModel)
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    model.releaseModelsBeforeQuit()
                    AppLaunch.appWillClose()
                }
        }
        Window("Filing Log", id: "filing-log") {
            FilingLogView(model: filingLogModel)
        }
        Window("Search Archive", id: "search-archive") {
            SearchArchiveView(model: searchArchiveModel)
        }
        .keyboardShortcut("f", modifiers: [.command, .shift])
        Settings {
            SettingsRoot(model: settingsModel)
                // Opening Settings turns Start off; the user turns it on again after the changes.
                .onAppear { model.setStart(false) }
        }
        .windowResizability(.contentSize)
    }
}
