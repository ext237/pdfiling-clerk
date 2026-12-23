import ClerkStorage
import Foundation

/// What the app does when it opens. CLERK-006-R01.
public enum AppLaunch {
    /// The App Group container, or a folder in Application Support when the system gives none.
    public static func containerURL() -> URL {
        if let url = ContainerLocation.url() {
            return url
        }
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let url = support.appendingPathComponent("PDFiling Clerk", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// Records that the app is open, with `state` `off`, and makes the model of the main window.
    @MainActor
    public static func makeModel() -> AppModel {
        let container = containerURL()
        try? SharedState(containerURL: container).appOpened(processID: getpid())
        return AppModel(engine: LiveRunEngine(containerURL: container))
    }

    /// Makes the model of the Settings window.
    @MainActor
    public static func makeSettingsModel() -> SettingsModel {
        SettingsModel(containerURL: containerURL())
    }

    /// Records that the app is closed.
    public static func appWillClose() {
        try? SharedState(containerURL: containerURL()).appClosed()
    }
}
