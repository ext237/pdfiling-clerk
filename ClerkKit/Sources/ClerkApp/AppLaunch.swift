import ClerkIndex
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

    /// Makes the model of the Filing Log window, with the history in the container. CLERK-009-R31.
    @MainActor
    public static func makeFilingLogModel() -> FilingLogModel {
        let container = containerURL()
        let history = try? FilingHistory(url: container.appendingPathComponent(FilingHistory.fileName))
        return FilingLogModel(
            history: history,
            loadProfiles: { FilingLogReveal.profileChoices(containerURL: container) },
            reveal: { FilingLogReveal.reveal($0, containerURL: container) })
    }

    /// Makes the model of the Search Archive window, with the archive index in the container. CLERK-010.
    @MainActor
    public static func makeSearchArchiveModel() -> SearchArchiveModel {
        let container = containerURL()
        let index = try? ArchiveIndex(url: container.appendingPathComponent(ArchiveIndex.fileName))
        let access = SearchArchiveAccess(containerURL: container)
        return SearchArchiveModel(index: index, loadSource: { access.load() })
    }

    /// Records that the app is closed.
    public static func appWillClose() {
        try? SharedState(containerURL: containerURL()).appClosed()
    }
}
