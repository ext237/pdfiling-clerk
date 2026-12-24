import ClerkModel
import ClerkStorage
import Foundation
import Testing

@Suite struct BackupRulesTests {
    static func profile(_ name: String) -> Profile {
        Profile(
            profileID: UUID(), name: name, ingestFolder: Data(), ingestFolderPath: "/In \(name)", ingestAccess: .ready,
            archiveRoot: Data(), archiveRootPath: "/Archive \(name)", archiveAccess: .ready, enabled: true,
            linkedProfileID: nil, ownSettings: .defaults(profileID: UUID()))
    }

    @Test func aBackupKeepsTheRulesOfItsProfiles() throws {
        let home = Self.profile("Home")
        var backup = SettingsBackup.make(from: [home], now: Date(timeIntervalSince1970: 0))
        let kept = SortingRule(
            profileID: home.profileID, issuer: "Acme", documentType: "Bill", matchTerms: ["Acme", "Bill"],
            categoryID: UUID(), dateMethod: DateMethod(label: "Date", precision: .day), state: .off, filedCount: 3, updatedAt: 5)
        let stray = SortingRule(
            profileID: UUID(), issuer: "Beta", documentType: "Bill", matchTerms: ["Beta", "Bill"],
            categoryID: UUID(), dateMethod: DateMethod(label: nil, precision: .month), updatedAt: 5)
        backup.rules = [kept, stray]
        let text = String(decoding: try backup.encoded(), as: UTF8.self)
        #expect(text.contains("\"match_terms\""))
        let read = try SettingsBackup.decode(try backup.encoded())
        #expect(read.rules == [kept, stray])
        #expect(read.restoredRules() == [kept])
    }

    @Test func aBackupWithNoRulesReads() throws {
        let backup = SettingsBackup.make(from: [Self.profile("Home")], now: Date(timeIntervalSince1970: 0))
        var json = try #require(try JSONSerialization.jsonObject(with: backup.encoded()) as? [String: Any])
        json.removeValue(forKey: "rules")
        let data = try JSONSerialization.data(withJSONObject: json)
        #expect(try SettingsBackup.decode(data).rules.isEmpty)
    }
}
