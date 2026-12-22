import ClerkModel
import Foundation

/// The content of `settings.json`.
package struct SettingsFile: Codable, Equatable, Sendable {
    package static let currentSchemaVersion = 1

    package var schemaVersion: Int
    package var profiles: [Profile]

    package init(schemaVersion: Int, profiles: [Profile]) {
        self.schemaVersion = schemaVersion
        self.profiles = profiles
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion = "schema_version"
        case profiles
    }

    /// Reads the file at `url`.
    /// A missing file gives `[]`. A file that cannot be read or decoded,
    /// or that has another `schema_version`, throws `.readFailed`.
    package static func readProfiles(at url: URL) throws(SettingsStoreError) -> [Profile] {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return []
        }
        guard
            let data = try? Data(contentsOf: url),
            let file = try? JSONDecoder().decode(SettingsFile.self, from: data),
            file.schemaVersion == currentSchemaVersion
        else {
            throw .readFailed(path: url.path)
        }
        return file.profiles
    }
}
