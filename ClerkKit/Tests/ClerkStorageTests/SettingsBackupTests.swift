// needs: swift
// run: swift test --package-path ClerkKit --filter SettingsBackupTests
//
// Acceptance tests of CLERK-012-T01. Protected: the developer does not change this file.
// Covers CLERK-012-R03, R04, R05, R06, R07, R08, R11, R12.

import ClerkModel
import ClerkStorage
import Foundation
import Testing

@Suite struct SettingsBackupTests {

    private static func profile(_ name: String, linkedTo link: UUID? = nil) -> Profile {
        let id = UUID()
        var settings = ProfileSettings.defaults(profileID: id)
        settings.watchInBackground = true
        return Profile(
            profileID: id, name: name, ingestFolder: Data([1, 2, 3]), ingestFolderPath: "/Users/me/In \(name)",
            ingestAccess: .ready, archiveRoot: Data([4, 5, 6]), archiveRootPath: "/Users/me/Archive \(name)",
            archiveAccess: .ready, enabled: true, linkedProfileID: link, ownSettings: settings)
    }

    private static func json(_ backup: SettingsBackup) throws -> [String: Any] {
        let object = try JSONSerialization.jsonObject(with: try backup.encoded())
        return object as? [String: Any] ?? [:]
    }

    @Test func aBackupHoldsTheProfilesWithNoBookmarkAndWatchingOff() throws {
        let home = Self.profile("Home")
        let work = Self.profile("Work", linkedTo: home.profileID)
        let now = Date(timeIntervalSince1970: 1_800_000_000)

        let backup = SettingsBackup.make(from: [home, work], now: now)

        #expect(backup.formatVersion == SettingsBackup.currentFormat)
        #expect(backup.exportedAt == now)
        #expect(backup.profiles.map(\.name) == ["Home", "Work"])
        #expect(backup.profiles[1].linkedProfileID == home.profileID)
        #expect(backup.profiles[0].ingestFolderPath == "/Users/me/In Home")
        #expect(backup.profiles[0].settings.watchInBackground == false)
        #expect(backup.profiles[0].settings.categories == home.ownSettings.categories)
        let text = String(decoding: try backup.encoded(), as: UTF8.self)
        #expect(text.contains("\"format_version\" : 1"))
        #expect(text.contains("2027-01-15T08:00:00Z"))
        #expect(!text.contains("bookmark"))
        #expect(!text.contains("ingest_access"))
        #expect(try Self.json(backup)["profiles"] != nil)
    }

    @Test func aBackupReadsBackAndRestoresWithEachFolderToChooseAgain() throws {
        let home = Self.profile("Home")
        let backup = SettingsBackup.make(from: [home], now: Date(timeIntervalSince1970: 1_800_000_000))

        let read = try SettingsBackup.decode(try backup.encoded())
        #expect(read == backup)

        let restored = read.restoredProfiles()
        #expect(restored.count == 1)
        #expect(restored[0].profileID == home.profileID)
        #expect(restored[0].name == "Home")
        #expect(restored[0].ingestFolder.isEmpty)
        #expect(restored[0].archiveRoot.isEmpty)
        #expect(restored[0].ingestAccess == .needsFolderAccess)
        #expect(restored[0].archiveAccess == .needsFolderAccess)
        #expect(restored[0].archiveRootPath == "/Users/me/Archive Home")
        #expect(restored[0].enabled == home.enabled)
        #expect(restored[0].ownSettings.watchInBackground == false)
        #expect(restored[0].ownSettings.categories == home.ownSettings.categories)
    }

    @Test func aBackupThatBreaksARuleIsRefusedWithTheFirstProblem() throws {
        let good = SettingsBackup.make(from: [Self.profile("Home")], now: Date())
        var newer = good
        newer.formatVersion = 2
        var badName = good
        badName.profiles[0].name = "   "
        var twice = SettingsBackup.make(from: [Self.profile("Home"), Self.profile("home")], now: Date())
        var badLink = good
        badLink.profiles[0].linkedProfileID = UUID()
        var badFolder = good
        badFolder.profiles[0].settings.categories[0].name = "a/b"

        #expect(throws: BackupError.newerFormat(2)) { try SettingsBackup.decode(try newer.encoded()) }
        #expect(throws: BackupError.unreadable) { try SettingsBackup.decode(Data("{\"a\":1}".utf8)) }
        #expect(throws: BackupError.unreadable) { try SettingsBackup.decode(Data("not json".utf8)) }
        #expect(throws: BackupError.tooLarge) {
            try SettingsBackup.decode(Data(repeating: 32, count: SettingsBackup.maxBytes + 1))
        }
        #expect(throws: BackupError.invalid("a profile has no name.")) { try SettingsBackup.decode(try badName.encoded()) }
        #expect(throws: BackupError.invalid("two profiles are named \"home\".")) {
            try SettingsBackup.decode(try twice.encoded())
        }
        #expect(throws: BackupError.invalid("the profile \"Home\" is linked to a profile that is not in the backup.")) {
            try SettingsBackup.decode(try badLink.encoded())
        }
        #expect(throws: BackupError.invalid("the profile \"Home\" has a folder named \"a/b\" that is not allowed.")) {
            try SettingsBackup.decode(try badFolder.encoded())
        }
        twice.profiles[1].profileID = twice.profiles[0].profileID
        twice.profiles[1].name = "Other"
        #expect(throws: BackupError.invalid("two profiles have the same ID.")) {
            try SettingsBackup.decode(try twice.encoded())
        }
        #expect(BackupError.newerFormat(2).message ==
            "This backup is from a newer version of PDFiling Clerk (format 2). Update the app first.")
        #expect(BackupError.invalid("a profile has no name.").message ==
            "This backup cannot be restored: a profile has no name.")
    }
}
