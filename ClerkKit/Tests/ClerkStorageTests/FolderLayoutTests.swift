// needs: swift
// run: swift test --package-path ClerkKit --filter FolderLayoutTests
//
// Acceptance tests of CLERK-001-T05. Protected: the developer does not change this file.
// Covers CLERK-001-R09, CLERK-001-R11, CLERK-001-R36, CLERK-001-S03.
// Automates CLERK-001-Q07 and CLERK-001-Q08.
//
// Tests 1 and 2 call the pure `FolderLayout.check` with path strings. Tests 3 and 4 use real folders
// in a temporary container, on the case-insensitive APFS volume of the temporary folder.

import ClerkModel
import ClerkStorage
import Foundation
import Testing

@Suite struct FolderLayoutTests {

    // MARK: - Pure check

    @Test func eachFolderLayoutRowGivesItsResult() {
        let root = "/Users/test/ClerkTest"
        let profileA = layoutProfile("A", ingest: "\(root)/A/In", archive: "\(root)/A/Out")
        let shared = layoutProfile("S", ingest: "\(root)/S", archive: "\(root)/S")

        // Each row: the ingest folder and the archive root of B, then the expected block.
        let rows: [LayoutRow] = [
            LayoutRow("\(root)/A/In", "\(root)/B/Out", .ingestSameAsIngest, false),
            LayoutRow("\(root)/A/In/B-In", "\(root)/B/Out", nil, false),
            LayoutRow("\(root)/A/Out/B-In", "\(root)/B/Out", .ingestInsideArchive, false),
            LayoutRow("\(root)/A/Out", "\(root)/B/Out", .ingestInsideArchive, false),
            LayoutRow("\(root)/B/In", "\(root)/A/Out", .archiveSameAsArchive, false),
            LayoutRow("\(root)/B/In", "\(root)/A/Out/Banks", .archiveInsideArchive, false),
            LayoutRow("\(root)/B/In", "\(root)/A/In/B-Out", nil, false),
            LayoutRow("\(root)/B/In", root, .ingestInsideArchive, true),
            LayoutRow("\(root)/B/In", "\(root)/A/In", .ingestInsideArchive, true),
            LayoutRow("\(root)/A", "\(root)/B/Out", nil, false),
            LayoutRow("/users/TEST/clerktest/a/in", "\(root)/B/Out", .ingestSameAsIngest, false),
            LayoutRow("/System/Volumes/Data\(root)/A/Out/X", "\(root)/B/Out", .ingestInsideArchive, false),
            LayoutRow("\(root)/A/Outbox", "\(root)/A/Inbox", nil, false),
        ]
        for row in rows {
            let profileB = layoutProfile("B", ingest: row.ingest, archive: row.archive)
            #expect(FolderLayout.check(profileB, against: [profileA]) == row.expected(other: profileA), "B: \(row.ingest), \(row.archive)")
        }

        // A shared-root profile: the rows about the ingest folder of A apply.
        let sharedRows: [LayoutRow] = [
            LayoutRow("\(root)/B/In", "\(root)/S/Out", nil, false),
            LayoutRow("\(root)/S/X", "\(root)/S/X", nil, false),
            LayoutRow("\(root)/S", "\(root)/S", .ingestSameAsIngest, false),
            LayoutRow("\(root)/B/In", "\(root)/S", .archiveSameAsArchive, false),
        ]
        for row in sharedRows {
            let profileB = layoutProfile("B", ingest: row.ingest, archive: row.archive)
            #expect(FolderLayout.check(profileB, against: [shared]) == row.expected(other: shared), "B: \(row.ingest), \(row.archive)")
        }

        // One block for each blocking profile, in the order of `others`. The profile itself is skipped.
        let profileB = layoutProfile("B", ingest: "\(root)/S", archive: "\(root)/A/Out/Banks")
        let free = layoutProfile("C", ingest: "\(root)/C/In", archive: "\(root)/C/Out")
        #expect(
            FolderLayout.check(profileB, against: [profileA, free, shared, profileB]) == [
                FolderLayoutBlock(rule: .archiveInsideArchive, isReversed: false, otherProfileID: profileA.profileID, otherProfileName: "A"),
                FolderLayoutBlock(rule: .ingestSameAsIngest, isReversed: false, otherProfileID: shared.profileID, otherProfileName: "S"),
            ]
        )

        // R11: the message names the rule and the other profile.
        let messages: [(FolderLayoutBlock, String)] = [
            (personalBlock(.ingestSameAsIngest, isReversed: false), "The ingest folder is the same folder as the ingest folder of Personal. Choose another folder."),
            (personalBlock(.ingestInsideArchive, isReversed: false), "The ingest folder is inside the archive root of Personal. Choose another folder."),
            (personalBlock(.ingestInsideArchive, isReversed: true), "The archive root contains the ingest folder of Personal. Choose another folder."),
            (personalBlock(.archiveSameAsArchive, isReversed: false), "The archive root is the same folder as the archive root of Personal. Choose another folder."),
            (personalBlock(.archiveInsideArchive, isReversed: false), "The archive root is inside the archive root of Personal. Choose another folder."),
            (personalBlock(.archiveInsideArchive, isReversed: true), "The archive root contains the archive root of Personal. Choose another folder."),
        ]
        for (block, text) in messages {
            #expect(block.message == text)
        }
    }

    @Test func layoutCheckIsSymmetricAndIgnoresCaseAndFirmlinks() {
        let domain = ["/r/a", "/r/a/b", "/r/a/b/c", "/r/ab", "/r/d"]
        var profiles: [Profile] = []
        for ingest in domain {
            for archive in domain {
                profiles.append(layoutProfile("P\(profiles.count)", ingest: ingest, archive: archive))
            }
        }

        for profileB in profiles {
            // R09: a profile never blocks itself, for each folder combination.
            #expect(FolderLayout.check(profileB, against: [profileB]).isEmpty)

            for profileA in profiles where profileA.profileID != profileB.profileID {
                let result = FolderLayout.check(profileB, against: [profileA])

                // Rule: at most one block, and it names A.
                #expect(result.count <= 1)
                #expect(result.allSatisfy { $0.otherProfileID == profileA.profileID && $0.otherProfileName == profileA.name })

                // Rule: a pair is blocked in both directions, or in neither.
                #expect(result.isEmpty == FolderLayout.check(profileA, against: [profileB]).isEmpty)

                // Rule: other case and the firmlink path of the Data volume give the same result.
                var variant = profileB
                variant.ingestFolderPath = "/System/Volumes/Data" + profileB.ingestFolderPath.uppercased()
                variant.archiveRootPath = profileB.archiveRootPath.uppercased()
                #expect(FolderLayout.check(variant, against: [profileA]) == result)

                // Rule: the same ingest folder always gives the first row.
                if profileB.ingestFolderPath == profileA.ingestFolderPath {
                    #expect(result.first?.rule == .ingestSameAsIngest)
                }

                // Rule: profiles with no folder in a folder of the other are never blocked. "/r/ab" is not in "/r/a".
                if !foldersOverlap(profileB, profileA) {
                    #expect(result.isEmpty)
                }
            }
        }

        #expect(FolderLayout.comparisonComponents("/System/Volumes/Data/Users/Test/A/") == ["users", "test", "a"])
        #expect(FolderLayout.comparisonComponents("/Users/test/Caf\u{65}\u{301}") == ["users", "test", "caf\u{e9}"])
    }

    // MARK: - Store

    @Test func blockedLayoutSavesNothingAndNamesTheOtherProfile() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let bookmarks = FolderBookmarks()
        for path in ["Folders/A/In/B-In", "Folders/A/Out/Banks", "Folders/B/In", "Folders/B/Out"] {
            _ = try makeFolder(container, path)
        }
        try FileManager.default.createSymbolicLink(
            at: container.url.appendingPathComponent("Folders/Link"),
            withDestinationURL: container.url.appendingPathComponent("Folders/A")
        )
        func ref(_ relativePath: String) throws -> FolderRef {
            try bookmarks.folderRef(for: container.url.appendingPathComponent(relativePath))
        }

        let store = SettingsStore(containerURL: container.url)
        let profileA = try await store.addProfile(
            ProfileDraft(name: "A", ingestFolder: try ref("Folders/A/In"), archiveRoot: try ref("Folders/A/Out"), linkedProfileID: nil)
        )
        let bytesBefore = try Data(contentsOf: container.settingsFile)

        // Each refused draft for B, with its expected rule. Lowercase paths and the link test R36 and S03.
        let refused: [LayoutRow] = [
            LayoutRow("Folders/A/In", "Folders/B/Out", .ingestSameAsIngest, false),
            LayoutRow("folders/a/in", "Folders/B/Out", .ingestSameAsIngest, false),
            LayoutRow("Folders/B/In", "Folders/Link/Out/Banks", .archiveInsideArchive, false),
            LayoutRow("Folders/B/In", "folders/a/out", .archiveSameAsArchive, false),
            LayoutRow("Folders/A/Out/Banks", "Folders/B/Out", .ingestInsideArchive, false),
        ]
        for row in refused {
            let draft = ProfileDraft(name: "B", ingestFolder: try ref(row.ingest), archiveRoot: try ref(row.archive), linkedProfileID: nil)
            await #expect(throws: SettingsStoreError.folderLayoutBlocked(row.expected(other: profileA))) {
                _ = try await store.addProfile(draft)
            }

            // Rule: a refused save changes nothing.
            #expect(await store.profiles == [profileA])
            #expect(try Data(contentsOf: container.settingsFile) == bytesBefore)
        }

        // Allowed: B is nested in the ingest folder of A.
        _ = try await store.addProfile(
            ProfileDraft(name: "B", ingestFolder: try ref("Folders/A/In/B-In"), archiveRoot: try ref("Folders/B/Out"), linkedProfileID: nil)
        )

        // R09 and Q07: separate, nested, and same folders in one profile save.
        for path in ["Folders/Q7/P1/In", "Folders/Q7/P1/Out", "Folders/Q7/P2/In/Out", "Folders/Q7/P3/Both"] {
            _ = try makeFolder(container, path)
        }
        let combinations = [
            ("Q7-separate", "Folders/Q7/P1/In", "Folders/Q7/P1/Out"),
            ("Q7-nested", "Folders/Q7/P2/In", "Folders/Q7/P2/In/Out"),
            ("Q7-same", "Folders/Q7/P3/Both", "Folders/Q7/P3/Both"),
        ]
        for (name, ingest, archive) in combinations {
            _ = try await store.addProfile(
                ProfileDraft(name: name, ingestFolder: try ref(ingest), archiveRoot: try ref(archive), linkedProfileID: nil)
            )
        }
        #expect(await store.profiles.map(\.name) == ["A", "B", "Q7-separate", "Q7-nested", "Q7-same"])
        #expect(try SettingsReader(containerURL: container.url).profiles().count == 5)
    }

    @Test func changedFolderPassesTheLayoutCheckBeforeSave() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let bookmarks = FolderBookmarks()
        for path in ["Folders/A/In/Out2", "Folders/A/Out/Banks", "Folders/B/In", "Folders/B/Out"] {
            _ = try makeFolder(container, path)
        }
        try FileManager.default.createSymbolicLink(
            at: container.url.appendingPathComponent("Folders/Link"),
            withDestinationURL: container.url.appendingPathComponent("Folders/A")
        )
        func url(_ relativePath: String) -> URL {
            container.url.appendingPathComponent(relativePath)
        }
        func ref(_ relativePath: String) throws -> FolderRef {
            try bookmarks.folderRef(for: url(relativePath))
        }

        let store = SettingsStore(containerURL: container.url)
        let profileA = try await store.addProfile(
            ProfileDraft(name: "A", ingestFolder: try ref("Folders/A/In"), archiveRoot: try ref("Folders/A/Out"), linkedProfileID: nil)
        )
        let profileB = try await store.addProfile(
            ProfileDraft(name: "B", ingestFolder: try ref("Folders/B/In"), archiveRoot: try ref("Folders/B/Out"), linkedProfileID: nil)
        )
        let bytesBefore = try Data(contentsOf: container.settingsFile)

        // R36: each refused change of a folder of B, with its expected rule.
        let refused: [FolderChange] = [
            FolderChange(folder: .archiveRoot, path: "Folders/A/Out/Banks", rule: .archiveInsideArchive),
            FolderChange(folder: .ingestFolder, path: "Folders/A/In", rule: .ingestSameAsIngest),
            FolderChange(folder: .ingestFolder, path: "Folders/Link/Out/Banks", rule: .ingestInsideArchive),
            FolderChange(folder: .archiveRoot, path: "folders/a/out", rule: .archiveSameAsArchive),
        ]
        for change in refused {
            let expected = FolderLayoutBlock(rule: change.rule, isReversed: false, otherProfileID: profileA.profileID, otherProfileName: "A")
            await #expect(throws: SettingsStoreError.folderLayoutBlocked([expected])) {
                _ = try await store.chooseFolder(id: profileB.profileID, folder: change.folder, url: url(change.path), using: bookmarks)
            }

            // Rule: a refused change writes nothing.
            #expect(await store.profiles == [profileA, profileB])
            #expect(try Data(contentsOf: container.settingsFile) == bytesBefore)
        }

        // Q08 step 4: the archive root of A moves inside its own ingest folder.
        let movedA = try await store.chooseFolder(
            id: profileA.profileID, folder: .archiveRoot, url: url("Folders/A/In/Out2"), using: bookmarks
        )
        #expect(movedA.archiveRootPath == canonicalPath(url("Folders/A/In/Out2")))

        // The old archive root of A is free now. The check uses the saved folders of A.
        let movedB = try await store.chooseFolder(
            id: profileB.profileID, folder: .archiveRoot, url: url("Folders/A/Out"), using: bookmarks
        )
        #expect(movedB.archiveRootPath == canonicalPath(url("Folders/A/Out")))
        #expect(try SettingsReader(containerURL: container.url).profiles() == [movedA, movedB])
    }
}

// MARK: - Helpers

/// One test row: two paths, and the expected Blocked row, or `nil` when the save is allowed.
private struct LayoutRow {
    let ingest: String
    let archive: String
    let rule: FolderLayoutRule?
    let isReversed: Bool

    init(_ ingest: String, _ archive: String, _ rule: FolderLayoutRule?, _ isReversed: Bool) {
        self.ingest = ingest
        self.archive = archive
        self.rule = rule
        self.isReversed = isReversed
    }

    func expected(other: Profile) -> [FolderLayoutBlock] {
        guard let rule else {
            return []
        }
        return [FolderLayoutBlock(rule: rule, isReversed: isReversed, otherProfileID: other.profileID, otherProfileName: other.name)]
    }
}

/// Makes a block that names the profile "Personal".
private func personalBlock(_ rule: FolderLayoutRule, isReversed: Bool) -> FolderLayoutBlock {
    FolderLayoutBlock(rule: rule, isReversed: isReversed, otherProfileID: UUID(), otherProfileName: "Personal")
}

/// One refused change of a folder of a saved profile.
private struct FolderChange {
    let folder: ProfileFolder
    let path: String
    let rule: FolderLayoutRule
}

/// Makes a profile with the given folder paths and empty bookmark data.
private func layoutProfile(_ name: String, ingest: String, archive: String) -> Profile {
    let profileID = UUID()
    return Profile(
        profileID: profileID,
        name: name,
        ingestFolder: Data(),
        ingestFolderPath: ingest,
        ingestAccess: .ready,
        archiveRoot: Data(),
        archiveRootPath: archive,
        archiveAccess: .ready,
        enabled: true,
        linkedProfileID: nil,
        ownSettings: .defaults(profileID: profileID)
    )
}

/// True when a folder of one profile is the same as, or inside, a folder of the other profile.
/// The test paths are lowercase, so a plain component compare is enough.
private func foldersOverlap(_ first: Profile, _ second: Profile) -> Bool {
    let firstFolders = [first.ingestFolderPath, first.archiveRootPath].map { $0.split(separator: "/") }
    let secondFolders = [second.ingestFolderPath, second.archiveRootPath].map { $0.split(separator: "/") }
    for left in firstFolders {
        for right in secondFolders where left.starts(with: right) || right.starts(with: left) {
            return true
        }
    }
    return false
}
