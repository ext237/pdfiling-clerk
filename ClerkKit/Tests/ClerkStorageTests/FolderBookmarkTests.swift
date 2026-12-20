// needs: swift
// run: swift test --package-path ClerkKit --filter FolderBookmarkTests
//
// Acceptance tests of CLERK-001-T03. Protected: the developer does not change this file.
// Covers CLERK-001-R05, CLERK-001-R06, CLERK-001-R07, CLERK-001-R08, CLERK-001-R23,
// CLERK-001-R29, CLERK-001-R30, CLERK-001-S01, CLERK-001-S02, CLERK-001-S06.
// Automates CLERK-001-Q14 step 1.
//
// The tests run without the App Sandbox. macOS makes security-scoped bookmarks also outside the
// sandbox, so the real `SystemBookmarkCodec` runs here. These checks need the app and are not here:
// a folder on a volume that is not mounted, and the sandbox refusal of a folder with no bookmark.

import ClerkModel
import ClerkStorage
import Darwin
import Foundation
import Testing

@Suite struct FolderBookmarkTests {

    // MARK: - Examples

    @Test func bookmarkResolvesAfterRestartAndStaleBookmarkIsReplaced() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let inbox = try makeFolder(container, "Folders/Inbox")
        let archive = try makeFolder(container, "Folders/Archive")
        let bookmarks = FolderBookmarks()

        // R05: the reference holds a bookmark and the resolved path.
        let inboxRef = try bookmarks.folderRef(for: inbox)
        let archiveRef = try bookmarks.folderRef(for: archive)
        #expect(inboxRef.path == canonicalPath(inbox))
        #expect(inboxRef.access == .ready)
        #expect(inboxRef.bookmark.isEmpty == false)
        #expect(archiveRef.path == canonicalPath(archive))

        let draft = ProfileDraft(name: "Work", ingestFolder: inboxRef, archiveRoot: archiveRef, linkedProfileID: nil)
        let saved = try await SettingsStore(containerURL: container.url).addProfile(draft)

        // R06: a new store, as after a restart, resolves the bookmarks. Nothing changed, so nothing is written.
        let bytesBefore = try Data(contentsOf: container.settingsFile)
        let reopened = try await SettingsStore(containerURL: container.url).refreshEnabledProfiles(using: bookmarks)
        #expect(reopened == [saved])
        #expect(try Data(contentsOf: container.settingsFile) == bytesBefore)

        // R08: a rename makes the bookmark stale. The store saves a new bookmark and the new path.
        let renamed = container.url.appendingPathComponent("Folders/Inbox2")
        try FileManager.default.moveItem(at: inbox, to: renamed)
        let refreshed = try await SettingsStore(containerURL: container.url)
            .refreshFolderAccess(id: saved.profileID, using: bookmarks)

        #expect(refreshed.ingestAccess == .ready)
        #expect(refreshed.ingestFolderPath == canonicalPath(renamed))
        #expect(refreshed.ingestFolder != inboxRef.bookmark)
        #expect(bookmarks.resolve(refreshed.ingestFolder).isStale == false)
        #expect(refreshed.archiveRoot == archiveRef.bookmark)
        #expect(try SettingsReader(containerURL: container.url).profiles() == [refreshed])
    }

    /// Rule: a failed or refused folder selection never changes `settings.json` or `profiles`.
    /// The test enumerates each folder of a profile with each kind of failure.
    @Test func failedBookmarkCreationSavesNothing() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let bookmarks = FolderBookmarks()
        let draft = ProfileDraft(
            name: "Work",
            ingestFolder: try bookmarks.folderRef(for: makeFolder(container, "Folders/Inbox")),
            archiveRoot: try bookmarks.folderRef(for: makeFolder(container, "Folders/Archive")),
            linkedProfileID: nil
        )
        let store = SettingsStore(containerURL: container.url)
        let saved = try await store.addProfile(draft)
        let bytesBefore = try Data(contentsOf: container.settingsFile)
        let newFolder = try makeFolder(container, "Folders/NewArchive")
        let reason = CocoaError(.fileReadNoPermission).localizedDescription
        let failing = FolderBookmarks(codec: FailingCodec())
        let missing = container.url.appendingPathComponent("Folders/Missing")

        // Each failure, with its exact error. `nil` means any `.bookmarkFailed` for that path.
        var cases: [SelectionCase] = [
            SelectionCase(url: newFolder, service: failing, expected: .bookmarkFailed(path: newFolder.path, reason: reason)),
            SelectionCase(url: missing, service: bookmarks, expected: nil),
        ]
        for trashPath in ["Folders/.Trash/Old", "Folders/.TRASHES/501/Old", "Folders/.Trash"] {
            let trashed = try makeFolder(container, trashPath)
            cases.append(SelectionCase(url: trashed, service: bookmarks, expected: .folderNotAvailable(path: trashed.path)))
        }

        for folder in [ProfileFolder.ingestFolder, .archiveRoot] {
            for selection in cases {
                let (url, expected) = (selection.url, selection.expected)
                let caught = await chooseError(store, saved.profileID, folder, url, selection.service)
                if let expected {
                    #expect(caught == .folderBookmarkFailed(expected), "\(folder) \(url.path)")
                } else if case .folderBookmarkFailed(.bookmarkFailed(let path, let text)) = caught {
                    #expect(path == url.path && text.isEmpty == false)
                } else {
                    Issue.record("\(folder) \(url.path): got \(String(describing: caught))")
                }
                #expect(await store.profiles == [saved])
                #expect(try Data(contentsOf: container.settingsFile) == bytesBefore)
            }
        }

        // A folder that works is saved, with its bookmark, path, and access.
        let chosen = try await store.chooseFolder(
            id: saved.profileID, folder: .archiveRoot, url: newFolder, using: bookmarks
        )
        #expect(chosen.archiveRootPath == canonicalPath(newFolder))
        #expect(chosen.archiveAccess == .ready)
        #expect(chosen.ingestFolder == saved.ingestFolder)
        #expect(try SettingsReader(containerURL: container.url).profiles() == [chosen])
    }

    /// Runs `chooseFolder` and returns its error, or `nil` when it succeeds.
    private func chooseError(
        _ store: SettingsStore,
        _ id: UUID,
        _ folder: ProfileFolder,
        _ url: URL,
        _ service: FolderBookmarks
    ) async -> SettingsStoreError? {
        do {
            _ = try await store.chooseFolder(id: id, folder: folder, url: url, using: service)
            return nil
        } catch {
            return error
        }
    }

    // MARK: - Properties

    /// Rule: a folder is `ready` only when its bookmark resolves to a folder that opens,
    /// outside each Trash. The resolved path comes from the bookmark, never from the stored path.
    @Test func lostTrashedOrUnreadableFolderNeedsFolderAccess() async throws {
        // Each folder state, with the expected access.
        for state in FolderState.allCases {
            let container = try TemporaryContainer()
            defer { container.remove() }
            let folder = try makeFolder(container, "Folders/Inbox")
            let bookmark = try FolderBookmarks().folderRef(for: folder).bookmark
            let current = try state.apply(to: folder, in: container)
            defer { state.restore(folder: folder, current: current) }

            let resolution = FolderBookmarks().resolve(bookmark)
            #expect(resolution.access == state.expectedAccess, "state \(state)")
            if state.expectedAccess == .ready, let current {
                #expect(resolution.url.map(canonicalPath) == canonicalPath(current), "state \(state)")
            }
        }

        // Random bookmark data never resolves.
        var generator = SeededGenerator(seed: 0xC1E7_0003)
        for _ in 0..<200 {
            let count = Int.random(in: 0...512, using: &generator)
            let bytes = (0..<count).map { _ in UInt8.random(in: 0...255, using: &generator) }
            let resolution = FolderBookmarks().resolve(Data(bytes))
            #expect(resolution == FolderResolution(access: .needsFolderAccess, url: nil, isStale: false))
        }

        try await checkTamperedStoredData()
    }

    /// Rule: the command-line path, `SettingsReader` plus `FolderBookmarks.resolve`, uses the
    /// resolved folder of each stale bookmark, and never changes `settings.json`.
    @Test func commandLineResolvesStaleBookmarksAndNeverWrites() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let store = SettingsStore(containerURL: container.url)
        var generator = SeededGenerator(seed: 0xC1E7_0006)
        let states: [FolderState] = [.normal, .renamed, .inUserTrash, .deleted]
        var expected: [UUID: (FolderState, URL?)] = [:]

        for index in 0..<12 {
            let inbox = try makeFolder(container, "Folders/In-\(index)")
            let archive = try makeFolder(container, "Folders/Out-\(index)")
            let draft = ProfileDraft(
                name: "P\(index)",
                ingestFolder: try FolderBookmarks().folderRef(for: inbox),
                archiveRoot: try FolderBookmarks().folderRef(for: archive),
                linkedProfileID: nil
            )
            let profile = try await store.addProfile(draft)
            let state = states.randomElement(using: &generator) ?? .normal
            expected[profile.profileID] = (state, try state.apply(to: inbox, in: container))
        }

        let path = container.settingsFile.path
        let bytesBefore = try Data(contentsOf: container.settingsFile)
        let dateBefore = try FileManager.default.attributesOfItem(atPath: path)[.modificationDate] as? Date

        for _ in 0..<3 {
            for profile in try SettingsReader(containerURL: container.url).profiles() {
                let (state, current) = try #require(expected[profile.profileID])
                let resolution = FolderBookmarks().resolve(profile.ingestFolder)
                #expect(resolution.access == state.expectedAccess, "\(profile.name) \(state)")
                #expect(resolution.isStale == (state == .renamed), "\(profile.name) \(state)")
                if state.expectedAccess == .ready, let current {
                    #expect(resolution.url.map(canonicalPath) == canonicalPath(current))
                }
                #expect(FolderBookmarks().resolve(profile.archiveRoot).access == .ready)
            }
        }

        #expect(try Data(contentsOf: container.settingsFile) == bytesBefore)
        #expect(try FileManager.default.attributesOfItem(atPath: path)[.modificationDate] as? Date == dateBefore)
    }

    // MARK: - Helpers of the property tests

    /// CLERK-001-S01: random bookmark data gives `needs_folder_access`, and a changed stored path is
    /// replaced by the path of the bookmark.
    private func checkTamperedStoredData() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let inbox = try makeFolder(container, "Folders/Inbox")
        let archive = try makeFolder(container, "Folders/Archive")
        let realRef = try FolderBookmarks().folderRef(for: inbox)
        let draft = ProfileDraft(
            name: "Work",
            ingestFolder: FolderRef(bookmark: Data([9, 9, 9, 9]), path: realRef.path, access: .ready),
            archiveRoot: FolderRef(
                bookmark: try FolderBookmarks().folderRef(for: archive).bookmark,
                path: "/Users/Shared/Documents",
                access: .ready
            ),
            linkedProfileID: nil
        )
        let store = SettingsStore(containerURL: container.url)
        let saved = try await store.addProfile(draft)

        let refreshed = try await store.refreshFolderAccess(id: saved.profileID, using: FolderBookmarks())
        #expect(refreshed.ingestAccess == .needsFolderAccess)
        #expect(refreshed.ingestFolder == Data([9, 9, 9, 9]))
        #expect(refreshed.ingestFolderPath == realRef.path)
        #expect(refreshed.archiveAccess == .ready)
        #expect(refreshed.archiveRootPath == canonicalPath(archive))
        #expect(try SettingsReader(containerURL: container.url).profiles() == [refreshed])
    }
}

// MARK: - Test support

/// The states of a folder after its bookmark was made.
enum FolderState: CaseIterable {
    case normal
    case renamed
    case inUserTrash
    case inVolumeTrash
    case trashedWithLinkAtOldPath
    case deleted
    case replacedByFile
    case unreadable

    var expectedAccess: FolderAccess {
        switch self {
        case .normal, .renamed:
            return .ready
        case .inUserTrash, .inVolumeTrash, .trashedWithLinkAtOldPath, .deleted, .replacedByFile, .unreadable:
            return .needsFolderAccess
        }
    }

    /// Puts `folder` in this state. Returns the place of the folder now, or `nil` when it is gone.
    func apply(to folder: URL, in container: TemporaryContainer) throws -> URL? {
        let manager = FileManager.default
        let name = folder.lastPathComponent
        switch self {
        case .normal:
            return folder
        case .renamed:
            return try move(folder, to: folder.deletingLastPathComponent().appendingPathComponent(name + "-renamed"))
        case .inUserTrash:
            return try move(folder, to: makeFolder(container, ".Trash").appendingPathComponent(name))
        case .inVolumeTrash:
            return try move(folder, to: makeFolder(container, ".Trashes/501").appendingPathComponent(name))
        case .trashedWithLinkAtOldPath:
            let trashed = try move(folder, to: makeFolder(container, ".Trash").appendingPathComponent(name))
            let documents = try makeFolder(container, "Documents")
            try manager.createSymbolicLink(at: folder, withDestinationURL: documents)
            return trashed
        case .deleted:
            try manager.removeItem(at: folder)
            return nil
        case .replacedByFile:
            try manager.removeItem(at: folder)
            #expect(manager.createFile(atPath: folder.path, contents: Data([1])))
            return nil
        case .unreadable:
            try manager.setAttributes([.posixPermissions: 0o000], ofItemAtPath: folder.path)
            return folder
        }
    }

    /// Gives the folder its permissions again, so that the container can be deleted.
    func restore(folder: URL, current: URL?) {
        guard self == .unreadable else {
            return
        }
        // The error is ignored on purpose. The container cleanup reports a folder that stays.
        try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path)
    }

    private func move(_ folder: URL, to destination: URL) throws -> URL {
        try FileManager.default.moveItem(at: folder, to: destination)
        return destination
    }
}

/// One refused folder selection, with its exact error. A `nil` error means any `.bookmarkFailed`.
struct SelectionCase {
    let url: URL
    let service: FolderBookmarks
    let expected: FolderBookmarkError?
}

/// A codec whose bookmark creation always fails, for CLERK-001-R30.
struct FailingCodec: BookmarkCodec {
    func makeBookmark(for folder: URL) throws -> Data {
        throw CocoaError(.fileReadNoPermission)
    }

    func resolve(_ bookmark: Data) throws -> ResolvedBookmark {
        throw CocoaError(.fileReadCorruptFile)
    }
}

/// Makes a folder at `relativePath` in the container, with its parent folders.
func makeFolder(_ container: TemporaryContainer, _ relativePath: String) throws -> URL {
    let url = container.url.appendingPathComponent(relativePath, isDirectory: true)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

/// The real path of `url`, after the system resolves each link, such as `/var` to `/private/var`.
func canonicalPath(_ url: URL) -> String {
    guard let resolved = realpath(url.path, nil) else {
        return url.path
    }
    defer { free(resolved) }
    return String(cString: resolved)
}
