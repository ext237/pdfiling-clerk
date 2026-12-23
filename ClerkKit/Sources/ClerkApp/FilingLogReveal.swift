import AppKit
import ClerkIndex
import ClerkModel
import ClerkStorage
import Foundation

/// Shows the PDF of a Filing Log entry in Finder. CLERK-009-R35.
enum FilingLogReveal {
    /// Opens the folders of the entry's profile, and shows the PDF in Finder if it is still there.
    @MainActor
    static func reveal(_ entry: HistoryEntry, containerURL: URL) -> Bool {
        let session = FolderAccessSession()
        defer { session.close() }
        let profiles = (try? SettingsReader(containerURL: containerURL).profiles()) ?? []
        if let profile = profiles.first(where: { $0.profileID == entry.profileID }) {
            _ = session.open(profile.archiveRoot)
            _ = session.open(profile.ingestFolder)
        }
        let url = URL(fileURLWithPath: entry.path)
        guard FileManager.default.fileExists(atPath: url.path) else {
            return false
        }
        NSWorkspace.shared.activateFileViewerSelecting([url])
        return true
    }

    /// The profiles of the filter, by name.
    static func profileChoices(containerURL: URL) -> [ProfileChoice] {
        let profiles = (try? SettingsReader(containerURL: containerURL).profiles()) ?? []
        return profiles
            .map { ProfileChoice(id: $0.profileID, name: $0.name) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
