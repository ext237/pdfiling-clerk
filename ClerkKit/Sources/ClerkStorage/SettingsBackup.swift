import ClerkModel
import Foundation

/// One profile in a settings backup: no folder bookmark, no folder access. CLERK-012-R03, R04.
public struct BackupProfile: Codable, Equatable, Sendable {
    public var profileID: UUID
    public var name: String
    /// The saved path of the ingest folder: the start location of the folder picker after a restore.
    public var ingestFolderPath: String
    /// The saved path of the archive root.
    public var archiveRootPath: String
    public var enabled: Bool
    public var linkedProfileID: UUID?
    /// The settings, with `watchInBackground` off.
    public var settings: ProfileSettings

    public init(
        profileID: UUID, name: String, ingestFolderPath: String, archiveRootPath: String, enabled: Bool,
        linkedProfileID: UUID?, settings: ProfileSettings
    ) {
        self.profileID = profileID
        self.name = name
        self.ingestFolderPath = ingestFolderPath
        self.archiveRootPath = archiveRootPath
        self.enabled = enabled
        self.linkedProfileID = linkedProfileID
        self.settings = settings
    }

    private enum CodingKeys: String, CodingKey {
        case profileID = "profile_id"
        case name
        case ingestFolderPath = "ingest_folder_path"
        case archiveRootPath = "archive_root_path"
        case enabled
        case linkedProfileID = "linked_profile_id"
        case settings
    }
}

/// Why a backup cannot be restored. CLERK-012-R06, R07, R08.
public enum BackupError: Error, Equatable, Sendable {
    /// The file is larger than `SettingsBackup.maxBytes`.
    case tooLarge
    /// The file is not a settings backup.
    case unreadable
    /// The backup has a newer format than this app.
    case newerFormat(Int)
    /// A field breaks a rule; the text names it.
    case invalid(String)

    /// The message for the person.
    public var message: String {
        switch self {
        case .newerFormat(let format):
            "This backup is from a newer version of PDFiling Clerk (format \(format)). Update the app first."
        case .tooLarge:
            "This backup cannot be restored: the file is too large."
        case .unreadable:
            "This backup cannot be restored: the file is not a PDFiling Clerk settings backup."
        case .invalid(let text):
            "This backup cannot be restored: \(text)"
        }
    }
}

/// The `settings_backup` file. CLERK-012-R03, R04, R05, R06.
public struct SettingsBackup: Codable, Equatable, Sendable {
    /// The format this app writes and reads.
    public static let currentFormat = 1
    /// The largest file a restore reads.
    public static let maxBytes = 5_000_000

    public var formatVersion: Int
    public var exportedAt: Date
    public var profiles: [BackupProfile]
    /// The learned sorting rules. A backup made before rules existed has none. CLERK-012 Data.
    public var rules: [SortingRule] = []
    /// The most rules a backup holds.
    public static let maxRules = 10_000

    public init(formatVersion: Int, exportedAt: Date, profiles: [BackupProfile]) {
        self.formatVersion = formatVersion
        self.exportedAt = exportedAt
        self.profiles = profiles
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        formatVersion = try values.decode(Int.self, forKey: .formatVersion)
        exportedAt = try values.decode(Date.self, forKey: .exportedAt)
        profiles = try values.decode([BackupProfile].self, forKey: .profiles)
        rules = try values.decodeIfPresent([SortingRule].self, forKey: .rules) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case formatVersion = "format_version"
        case exportedAt = "exported_at"
        case profiles
        case rules
    }

    /// The rules to save after a restore: those of the profiles in the backup.
    public func restoredRules() -> [SortingRule] {
        let kept = Set(profiles.map(\.profileID))
        return rules.filter { kept.contains($0.profileID) }
    }

    /// The backup of `profiles`, in their order, with `watchInBackground` off.
    public static func make(from profiles: [Profile], now: Date) -> SettingsBackup {
        let backupProfiles = profiles.map { profile in
            var settings = profile.ownSettings
            settings.watchInBackground = false

            return BackupProfile(
                profileID: profile.profileID,
                name: profile.name,
                ingestFolderPath: profile.ingestFolderPath,
                archiveRootPath: profile.archiveRootPath,
                enabled: profile.enabled,
                linkedProfileID: profile.linkedProfileID,
                settings: settings
            )
        }

        return SettingsBackup(formatVersion: currentFormat, exportedAt: now, profiles: backupProfiles)
    }

    /// The JSON of the backup: sorted keys, pretty printed, dates in ISO 8601.
    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        return try encoder.encode(self)
    }

    /// Reads and checks a backup. Throws the first problem found.
    public static func decode(_ data: Data) throws(BackupError) -> SettingsBackup {
        if data.count > maxBytes { throw .tooLarge }
        let format: Int
        do {
            format = try JSONDecoder().decode(FormatOnly.self, from: data).formatVersion
        } catch {
            throw .unreadable
        }
        if format > currentFormat { throw .newerFormat(format) }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let backup: SettingsBackup
        do {
            backup = try decoder.decode(SettingsBackup.self, from: data)
        } catch {
            throw .unreadable
        }
        try check(backup)
        return backup
    }

    /// The profiles to save after a restore: no bookmarks, each folder `needsFolderAccess`, watching off.
    public func restoredProfiles() -> [Profile] {
        return self.profiles.map { backupProfile in
            var settings = backupProfile.settings
            settings.watchInBackground = false

            return Profile(
                profileID: backupProfile.profileID,
                name: backupProfile.name,
                ingestFolder: Data(),
                ingestFolderPath: backupProfile.ingestFolderPath,
                ingestAccess: .needsFolderAccess,
                archiveRoot: Data(),
                archiveRootPath: backupProfile.archiveRootPath,
                archiveAccess: .needsFolderAccess,
                enabled: backupProfile.enabled,
                linkedProfileID: backupProfile.linkedProfileID,
                ownSettings: settings
            )
        }
    }

    /// Private helper to check backup rules.
    private static func check(_ backup: SettingsBackup) throws(BackupError) {
        if backup.rules.count > maxRules {
            throw .invalid("the backup has more than 10,000 rules.")
        }
        // First, check for duplicate profile IDs
        let profileIDs = backup.profiles.map { $0.profileID }
        if Set(profileIDs).count != profileIDs.count {
            throw .invalid("two profiles have the same ID.")
        }

        // Then check each profile individually
        var names: [String] = []
        for profile in backup.profiles {
            // Check profile name
            do {
                _ = try ProfileName.validate(profile.name, existingNames: names)
            } catch {
                switch error {
                case .empty:
                    throw .invalid("a profile has no name.")
                case .tooLong:
                    throw .invalid("the profile name \"\(profile.name)\" is too long.")
                case .duplicate:
                    throw .invalid("two profiles are named \"\(profile.name)\".")
                }
            }

            // Check linked profile ID
            if let linkedProfileID = profile.linkedProfileID {
                let hasLinkedProfile = backup.profiles.contains { $0.profileID == linkedProfileID }
                if !hasLinkedProfile {
                    throw .invalid("the profile \"\(profile.name)\" is linked to a profile that is not in the backup.")
                }
            }

            // Check each category name
            for category in profile.settings.categories {
                if !category.removed, let problem = CategoryName.problem(category.name) {
                    throw .invalid("the profile \"\(profile.name)\" has a folder named \"\(category.name)\" that is not allowed.")
                }
            }

            // Add the name to the list for next iteration
            names.append(profile.name)
        }
    }

    /// Private struct to decode just the format version.
    private struct FormatOnly: Decodable {
        let formatVersion: Int

        private enum CodingKeys: String, CodingKey {
            case formatVersion = "format_version"
        }
    }
}
