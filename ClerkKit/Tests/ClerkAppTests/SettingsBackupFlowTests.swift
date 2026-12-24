// needs: swift
// run: swift test --package-path ClerkKit --filter SettingsBackupFlowTests
//
// Covers CLERK-012-R09, R10, R15, R16.

import ClerkApp
import ClerkModel
import ClerkStorage
import Foundation
import Testing

@MainActor @Suite struct SettingsBackupFlowTests {

    private static func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("BackupFlow-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// On the same Mac, a restored folder that the app can open keeps its access.
    @Test func anExportRestoresTheSameProfilesAndKeepsFolderAccessOnThisMac() async throws {
        let container = try Self.folder()
        defer { try? FileManager.default.removeItem(at: container) }
        let id = UUID()
        let profile = Profile(
            profileID: id, name: "Home", ingestFolder: Data([1]), ingestFolderPath: "/In", ingestAccess: .ready,
            archiveRoot: Data([2]), archiveRootPath: "/Archive", archiveAccess: .ready, enabled: true,
            linkedProfileID: nil, ownSettings: .defaults(profileID: id))
        let store = SettingsStore(containerURL: container)
        try await store.replaceAll(with: [profile])
        let model = SettingsModel(containerURL: container, listModels: { _ in nil })
        await model.load()
        let file = container.appendingPathComponent("backup.json")

        #expect(model.exportBackup(to: file))
        let backup = try #require(model.readBackup(at: file))
        #expect(model.restoreSummary(backup) ==
            "Restore replaces all profiles, categories, and rules. 1 profiles in the backup. 0 current profiles that are not in the backup will be removed.")

        #expect(await model.restore(backup))
        #expect(model.profiles.map(\.profileID) == [id])
        #expect(model.profiles.first?.ingestAccess == .ready)
        #expect(try SettingsReader(containerURL: container).profiles().first?.archiveRoot == Data([2]))
    }

    @Test func aRestoreWaitsForARunAndABadFileSaysWhy() async throws {
        let container = try Self.folder()
        defer { try? FileManager.default.removeItem(at: container) }
        let model = SettingsModel(containerURL: container, listModels: { _ in nil })
        await model.load()
        let backup = SettingsBackup.make(from: [], now: Date())

        let lock = RunLock(containerURL: container)
        _ = try lock.acquire(holder: "clerk", processID: 222)
        #expect(await model.restore(backup) == false)
        #expect(model.errorMessage == SettingsModel.restoreWaitMessage)
        lock.release()

        let bad = container.appendingPathComponent("bad.json")
        try Data("nothing".utf8).write(to: bad)
        #expect(model.readBackup(at: bad) == nil)
        #expect(model.errorMessage == BackupError.unreadable.message)
    }
}
