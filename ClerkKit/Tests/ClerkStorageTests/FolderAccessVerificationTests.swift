// needs: swift
// run: swift test --package-path ClerkKit --filter FolderAccessVerificationTests
//
// Acceptance tests of CLERK-001-T04. Protected: the developer does not change this file.
// Covers CLERK-001-R32 and CLERK-001-S02.
//
// The tests run without the App Sandbox. They cannot show that a security scope starts.
// They show that `VerifiedFolder.url` is the exact URL of the codec, which carries the scope.

import ClerkModel
import ClerkStorage
import Darwin
import Foundation
import Testing

@Suite struct FolderAccessVerificationTests {

    // MARK: - Examples

    @Test func readyProfileGivesTheCodecURLAndTheCanonicalURL() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let inbox = try makeFolder(container, "Folders/Inbox")
        let archive = try makeFolder(container, "Folders/Archive")

        // The temporary folder is under `/var`, so the codec URL and the canonical URL differ.
        try #require(inbox.path != canonicalPath(inbox))

        var profile = try await savedProfile(in: container)
        profile.ingestFolder = Data([1])
        profile.archiveRoot = Data([2])
        profile.ingestFolderPath = "/Users/Shared/Documents"
        profile.archiveRootPath = ""
        let codec = MapCodec(urls: [Data([1]): inbox, Data([2]): archive])
        let bytesBefore = try Data(contentsOf: container.settingsFile)

        let result = FolderAccess.verify(profile, codec: codec)

        // The URL is the codec URL itself. The stored paths are never used.
        let expected = FolderVerification.ready(
            profileID: profile.profileID,
            ingest: VerifiedFolder(
                folder: .ingestFolder,
                url: inbox,
                canonicalURL: URL(fileURLWithPath: canonicalPath(inbox), isDirectory: true)
            ),
            archive: VerifiedFolder(
                folder: .archiveRoot,
                url: archive,
                canonicalURL: URL(fileURLWithPath: canonicalPath(archive), isDirectory: true)
            )
        )
        #expect(result == expected)

        // The public entry point uses the system codec with the real bookmarks.
        let bookmarks = FolderBookmarks()
        var real = profile
        real.ingestFolder = try bookmarks.folderRef(for: inbox).bookmark
        real.archiveRoot = try bookmarks.folderRef(for: archive).bookmark
        guard case let .ready(_, ingest, archived) = FolderAccess.verify(real) else {
            Issue.record("The real bookmarks must verify as ready.")
            return
        }
        #expect(ingest.canonicalURL.path == canonicalPath(inbox))
        #expect(archived.canonicalURL.path == canonicalPath(archive))
        #expect(try Data(contentsOf: container.settingsFile) == bytesBefore)
    }

    // MARK: - Properties

    /// Rule: `verify` is `ready` only when both folders resolve to `ready`.
    /// A refusal names each failed folder, ingest folder first. A stored `needs_folder_access` also fails.
    @Test func eachFolderStateGivesTheExpectedVerification() async throws {
        let template = try await templateProfile()

        // Each pair of folder states, each pair in its own container.
        for ingestState in FolderState.allCases {
            for archiveState in FolderState.allCases {
                let container = try TemporaryContainer()
                defer { container.remove() }
                let profile = try preparedProfile(
                    template,
                    in: container,
                    ingestState: ingestState,
                    archiveState: archiveState
                )
                let result = FolderAccess.verify(profile.profile)
                profile.restore()

                var failed: [ProfileFolder] = []
                if ingestState.expectedAccess != .ready {
                    failed.append(.ingestFolder)
                }
                if archiveState.expectedAccess != .ready {
                    failed.append(.archiveRoot)
                }
                if failed.isEmpty {
                    guard case let .ready(id, ingest, archive) = result else {
                        Issue.record("\(ingestState), \(archiveState): expected ready, got \(result)")
                        continue
                    }
                    #expect(id == template.profileID)
                    #expect(ingest.canonicalURL.path == profile.ingestPath)
                    #expect(archive.canonicalURL.path == profile.archivePath)
                } else {
                    #expect(
                        result == .refused(profileID: template.profileID, failedFolders: failed),
                        "\(ingestState), \(archiveState)"
                    )
                }
            }
        }

        // Random bytes in place of the ingest bookmark.
        let container = try TemporaryContainer()
        defer { container.remove() }
        let good = try preparedProfile(template, in: container, ingestState: .normal, archiveState: .normal)
        var generator = SeededGenerator(seed: 0xC1E7_0004)
        for _ in 0..<100 {
            var profile = good.profile
            let count = Int.random(in: 0...512, using: &generator)
            profile.ingestFolder = Data((0..<count).map { _ in UInt8.random(in: 0...255, using: &generator) })
            #expect(
                FolderAccess.verify(profile) == .refused(profileID: template.profileID, failedFolders: [.ingestFolder])
            )
        }

        // A stored `needs_folder_access` refuses that folder, also when the folder opens now.
        var storedIngest = good.profile
        storedIngest.ingestAccess = .needsFolderAccess
        #expect(
            FolderAccess.verify(storedIngest)
                == .refused(profileID: template.profileID, failedFolders: [.ingestFolder])
        )
        var storedBoth = storedIngest
        storedBoth.archiveAccess = .needsFolderAccess
        #expect(
            FolderAccess.verify(storedBoth)
                == .refused(profileID: template.profileID, failedFolders: [.ingestFolder, .archiveRoot])
        )
    }

    /// Rule: each call checks the folders again. A result is never kept from an earlier call.
    /// `verify` never writes a file.
    @Test func accessIsCheckedAgainBeforeEachPdf() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let inbox = try makeFolder(container, "Folders/Inbox")
        let archive = try makeFolder(container, "Folders/Archive")
        let bookmarks = FolderBookmarks()
        let draft = ProfileDraft(
            name: "Work",
            ingestFolder: try bookmarks.folderRef(for: inbox),
            archiveRoot: try bookmarks.folderRef(for: archive),
            linkedProfileID: nil
        )
        let profile = try await SettingsStore(containerURL: container.url).addProfile(draft)
        let bytesBefore = try Data(contentsOf: container.settingsFile)
        let dateBefore = try modificationDate(container.settingsFile)
        let id = profile.profileID

        // PDF 1: both folders open.
        guard case .ready = FolderAccess.verify(profile) else {
            Issue.record("PDF 1 must verify as ready.")
            return
        }

        // PDF 2: the archive root went into the Trash after PDF 1 (CLERK-001-Q12 step 3).
        let trash = try makeFolder(container, ".Trash")
        try FileManager.default.moveItem(at: archive, to: trash.appendingPathComponent("Archive"))
        #expect(FolderAccess.verify(profile) == .refused(profileID: id, failedFolders: [.archiveRoot]))

        // PDF 3: the ingest folder went into the Trash, and a link to `Documents` took its place (CLERK-001-S02).
        let documents = try makeFolder(container, "Documents")
        try FileManager.default.moveItem(at: inbox, to: trash.appendingPathComponent("Inbox"))
        try FileManager.default.createSymbolicLink(at: inbox, withDestinationURL: documents)
        #expect(FolderAccess.verify(profile) == .refused(profileID: id, failedFolders: [.ingestFolder, .archiveRoot]))

        // PDF 4: both folders are back at their old places. The check passes again.
        try FileManager.default.removeItem(at: inbox)
        try FileManager.default.moveItem(at: trash.appendingPathComponent("Inbox"), to: inbox)
        try FileManager.default.moveItem(at: trash.appendingPathComponent("Archive"), to: archive)
        guard case let .ready(_, ingest, archived) = FolderAccess.verify(profile) else {
            Issue.record("PDF 4 must verify as ready.")
            return
        }
        #expect(ingest.canonicalURL.path == canonicalPath(inbox))
        #expect(archived.canonicalURL.path == canonicalPath(archive))

        // No call changed the profile store.
        #expect(try Data(contentsOf: container.settingsFile) == bytesBefore)
        #expect(try modificationDate(container.settingsFile) == dateBefore)
    }
}

// MARK: - Test support

/// A codec that resolves fixed bookmark bytes to fixed URLs, and makes no bookmarks.
struct MapCodec: BookmarkCodec {
    let urls: [Data: URL]

    func makeBookmark(for folder: URL) throws -> Data {
        throw CocoaError(.fileWriteUnknown)
    }

    func resolve(_ bookmark: Data) throws -> ResolvedBookmark {
        guard let url = urls[bookmark] else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return ResolvedBookmark(url: url, isStale: false)
    }
}

/// A profile whose folders are in given states, with the paths of the folders now.
struct PreparedProfile {
    let profile: Profile
    let ingestPath: String?
    let archivePath: String?
    let restore: () -> Void
}

/// Saves profile "Work" with placeholder folders, in `container`.
private func savedProfile(in container: TemporaryContainer) async throws -> Profile {
    let draft = ProfileDraft(
        name: "Work",
        ingestFolder: FolderRef(bookmark: Data([9]), path: "/In", access: .ready),
        archiveRoot: FolderRef(bookmark: Data([8]), path: "/Out", access: .ready),
        linkedProfileID: nil
    )
    return try await SettingsStore(containerURL: container.url).addProfile(draft)
}

/// A saved profile to copy. Its container is deleted at once.
private func templateProfile() async throws -> Profile {
    let container = try TemporaryContainer()
    defer { container.remove() }
    return try await savedProfile(in: container)
}

/// Makes both folders with real bookmarks, then puts each folder in its state.
private func preparedProfile(
    _ template: Profile,
    in container: TemporaryContainer,
    ingestState: FolderState,
    archiveState: FolderState
) throws -> PreparedProfile {
    let bookmarks = FolderBookmarks()
    let inbox = try makeFolder(container, "Folders/Inbox")
    let archive = try makeFolder(container, "Folders/Archive")
    var profile = template
    profile.ingestFolder = try bookmarks.folderRef(for: inbox).bookmark
    profile.archiveRoot = try bookmarks.folderRef(for: archive).bookmark
    profile.ingestAccess = .ready
    profile.archiveAccess = .ready

    let ingestNow = try ingestState.apply(to: inbox, in: container)
    let archiveNow = try archiveState.apply(to: archive, in: container)
    return PreparedProfile(
        profile: profile,
        ingestPath: ingestNow.map(canonicalPath),
        archivePath: archiveNow.map(canonicalPath),
        restore: {
            ingestState.restore(folder: inbox, current: ingestNow)
            archiveState.restore(folder: archive, current: archiveNow)
        }
    )
}

/// The modification date of a file.
private func modificationDate(_ url: URL) throws -> Date? {
    try url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
}
