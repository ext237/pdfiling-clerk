import AppKit
import ClerkApp
import SwiftUI

@main
struct PDFilingClerkApp: App {
    @State private var model = AppLaunch.makeModel()

    var body: some Scene {
        Window("PDFiling Clerk", id: "main") {
            MainWindow(model: model)
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    AppLaunch.appWillClose()
                }
        }
    }
}
