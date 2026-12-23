// needs: swift
// run: swift test --package-path ClerkKit --filter SettingsStoreProfilesTests
//
// Acceptance tests of CLERK-001-T09-SUB1. Protected: the developer does not change this file.
// Covers CLERK-001-R01, CLERK-001-R16, CLERK-001-R21.

import ClerkModel
import ClerkStorage
import Foundation
import Testing

@Suite struct SettingsStoreProfilesTests {

    private static func addProfile(_ name: String, in container: TemporaryContainer, store: SettingsStore) async throws -> Profile {
        let bookmarks = FolderBookmarks()
        let draft = ProfileDraft(
            name: name,
            ingestFolder: try bookmarks.folderRef(for: try makeFolder(container, "\(name)/Inbox")),
            archiveRoot: try bookmarks.folderRef(for: try makeFolder(container, "\(name)/Archive")),
            linkedProfileID: nil)
        return try await store.addProfile(draft)
    }

    @Test func disableAndEnableAreSaved() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let store = SettingsStore(containerURL: container.url)
        let home = try await Self.addProfile("Home", in: container, store: store)

        let off = try await store.setEnabled(id: home.profileID, to: false, using: FolderBookmarks())
        #expect(!off.enabled)
        #expect(try SettingsReader(containerURL: container.url).profiles().first?.enabled == false)

        let on = try await store.setEnabled(id: home.profileID, to: true, using: FolderBookmarks())
        #expect(on.enabled)
        #expect(on.ingestAccess == .ready)
        #expect(try SettingsReader(containerURL: container.url).profiles().first?.enabled == true)

        await #expect(throws: SettingsStoreError.profileNotFound(UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID())) {
            _ = try await store.setEnabled(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID(), to: false, using: FolderBookmarks())
        }
    }

    @Test func removeKeepsTheFilesAndTheOtherProfiles() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let store = SettingsStore(containerURL: container.url)
        let home = try await Self.addProfile("Home", in: container, store: store)
        let work = try await Self.addProfile("Work", in: container, store: store)
        let pdf = container.url.appendingPathComponent("Home/Inbox/a.pdf")
        try Data("%PDF-1.4\n".utf8).write(to: pdf)

        try await store.removeProfile(id: home.profileID)

        #expect(await store.profiles.map(\.profileID) == [work.profileID])
        #expect(try SettingsReader(containerURL: container.url).profiles().map(\.profileID) == [work.profileID])
        #expect(FileManager.default.fileExists(atPath: pdf.path))
    }

    @Test func removingALinkedToProfileCopiesItsSettings() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let store = SettingsStore(containerURL: container.url)
        let personal = try await Self.addProfile("Personal", in: container, store: store)
        let work = try await Self.addProfile("Work", in: container, store: store)
        var settings = personal.ownSettings
        settings.ollamaModel = "qwen3:8b"
        _ = try await store.updateOwnSettings(profileID: personal.profileID, to: settings)
        _ = try await store.setLink(profileID: work.profileID, to: personal.profileID)

        try await store.removeProfile(id: personal.profileID)

        let saved = try SettingsReader(containerURL: container.url).profiles()
        #expect(saved.count == 1)
        let kept = try #require(saved.first)
        #expect(kept.profileID == work.profileID)
        #expect(kept.linkedProfileID == nil)
        #expect(kept.ownSettings == settings)
    }
}
