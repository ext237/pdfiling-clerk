// Milestone 1 review: two stores on the same settings file, such as the Settings window and a run.

import ClerkModel
import ClerkStorage
import Foundation
import Testing

@Suite struct TwoWritersTests {

    @Test func aSecondStoreDoesNotOverwriteTheFirstStoresChange() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let first = SettingsStore(containerURL: container.url)
        let second = SettingsStore(containerURL: container.url)
        try await first.load()
        try await second.load()
        let bookmarks = FolderBookmarks()

        _ = try await first.addProfile(ProfileDraft(
            name: "Home", ingestFolder: try bookmarks.folderRef(for: try makeFolder(container, "H/In")),
            archiveRoot: try bookmarks.folderRef(for: try makeFolder(container, "H/Ar")), linkedProfileID: nil))
        _ = try await second.addProfile(ProfileDraft(
            name: "Work", ingestFolder: try bookmarks.folderRef(for: try makeFolder(container, "W/In")),
            archiveRoot: try bookmarks.folderRef(for: try makeFolder(container, "W/Ar")), linkedProfileID: nil))

        let saved = try SettingsReader(containerURL: container.url).profiles()
        #expect(saved.map(\.name) == ["Home", "Work"])
    }
}
