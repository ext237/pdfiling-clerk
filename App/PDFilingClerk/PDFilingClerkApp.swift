import AppKit
import ClerkApp
import SwiftUI

@main
struct PDFilingClerkApp: App {
    @State private var model = AppLaunch.makeModel()
    @State private var settingsModel = AppLaunch.makeSettingsModel()

    var body: some Scene {
        Window("PDFiling Clerk", id: "main") {
            MainWindow(model: model)
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    AppLaunch.appWillClose()
                }
        }
        Settings {
            SettingsView(model: settingsModel)
        }
    }
}
