// The Folders page actions of the settings model. Covers CLERK-007-R15, R21, R32, R33.

@testable import ClerkApp
import ClerkModel
import ClerkStorage
import Foundation
import Testing

@MainActor
@Suite struct SettingsFoldersTests {

    private struct Setup {
        let root: URL
        let container: URL
        let archive: URL
        let model: SettingsModel
        let profileID: UUID
    }

    private static func setUp() async throws -> Setup {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("SettingsFoldersTests-\(UUID().uuidString)", isDirectory: true)
        let container = root.appendingPathComponent("Container")
        let inbox = root.appendingPathComponent("Inbox")
        let archive = root.appendingPathComponent("Archive")
        for url in [container, inbox, archive] {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        let model = SettingsModel(containerURL: container) { _ in [] }
        #expect(await model.addProfile(name: "Home", ingest: inbox, archive: archive))
        await model.refreshFolders()
        let profileID = try #require(model.profiles.first).profileID
        return Setup(root: root, container: container, archive: archive, model: model, profileID: profileID)
    }

    private static func exists(_ name: String, in archive: URL) -> Bool {
        FileManager.default.fileExists(atPath: archive.appendingPathComponent(name).path)
    }

    @Test func addRenameAndCheckChangeTheFoldersAndTheList() async throws {
        let setup = try await Self.setUp()
        defer { try? FileManager.default.removeItem(at: setup.root) }
        let model = setup.model

        #expect(model.folders(of: setup.profileID).count == FilingCategory.starterCategoryNames.count)
        #expect(await model.addFolder(setup.profileID, name: "Pets"))
        #expect(Self.exists("Pets", in: setup.archive))

        let pets = try #require(model.folders(of: setup.profileID).first { $0.name == "Pets" })
        #expect(await model.renameFolder(setup.profileID, pets.id, to: "Animals"))
        #expect(Self.exists("Animals", in: setup.archive))
        #expect(!Self.exists("Pets", in: setup.archive))

        await model.setFolderChecked(setup.profileID, pets.id, false)
        #expect(model.folders(of: setup.profileID).first { $0.id == pets.id }?.checked == false)
        #expect(model.errorMessage == nil)
    }

    @Test func refusalsShowTheirMessage() async throws {
        let setup = try await Self.setUp()
        defer { try? FileManager.default.removeItem(at: setup.root) }
        let model = setup.model

        #expect(!(await model.addFolder(setup.profileID, name: "needs-review")))
        #expect(model.errorMessage == "PDFiling Clerk uses that folder name for its own folders.")

        try Data("x".utf8).write(to: setup.archive.appendingPathComponent("Banks/statement.pdf"))
        let banks = try #require(model.folders(of: setup.profileID).first { $0.name == "Banks" })
        await model.removeFolder(setup.profileID, banks.id)
        #expect(model.errorMessage == "Banks has files. Move them in Finder first, or uncheck it so that no new PDF goes there.")
        #expect(Self.exists("Banks", in: setup.archive))
    }

    @Test func renameAndRemoveWaitForARunToEnd() async throws {
        let setup = try await Self.setUp()
        defer { try? FileManager.default.removeItem(at: setup.root) }
        let lock = RunLock(containerURL: setup.container)
        _ = try lock.acquire(holder: "clerk")
        defer { lock.release() }
        let water = try #require(setup.model.folders(of: setup.profileID).first { $0.name == "Water" })

        #expect(!(await setup.model.renameFolder(setup.profileID, water.id, to: "Utilities")))
        #expect(setup.model.errorMessage == "PDFiling Clerk is filing. Wait until the current PDF is done, then try again.")
        #expect(Self.exists("Water", in: setup.archive))
    }
}

/// A holder file left by a run that stopped early does not block a rename.
@MainActor
@Suite struct StaleRunLockTests {
    @Test func aLeftoverHolderFileIsNotARun() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("StaleRunLockTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let lock = RunLock(containerURL: root)
        _ = try lock.acquire(holder: "app")
        #expect(RunLock.isHeld(containerURL: root))
        lock.release()
        try Data(#"{"holder":"app","process_id":1,"started_at":"2026-12-23T10:00:00Z"}"#.utf8)
            .write(to: root.appendingPathComponent(RunLock.holderFileName))

        #expect(!RunLock.isHeld(containerURL: root))
    }
}
