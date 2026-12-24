import ClerkModel
import Darwin
import Foundation

extension SettingsStore {
    /// Reloads before a change and repeats the last load failure until a successful load.
    func loadIfNeeded() throws(SettingsStoreError) {
        if let readFailure {
            throw readFailure
        }
        try load()
    }

    /// Validates a profile name and maps validation failures to store errors.
    func validatedName(_ raw: String, existingNames: [String]) throws(SettingsStoreError) -> String {
        do throws(ProfileNameError) {
            return try ProfileName.validate(raw, existingNames: existingNames)
        } catch {
            throw .invalidName(error)
        }
    }

    /// Writes settings atomically, preserving the old file when a step fails.
    func write(_ newProfiles: [Profile]) throws(SettingsStoreError) {
        let path = fileURL.path
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let file = SettingsFile(schemaVersion: SettingsFile.currentSchemaVersion, profiles: newProfiles)
        guard let data = try? encoder.encode(file) else {
            throw .writeFailed(path: path)
        }

        let temporaryName = ".\(Self.fileName).\(UUID().uuidString).tmp"
        let temporaryPath = containerURL.appendingPathComponent(temporaryName).path
        let created = FileManager.default.createFile(
            atPath: temporaryPath,
            contents: data,
            attributes: [.posixPermissions: 0o600]
        )
        guard created else {
            // The cleanup error is ignored on purpose. The real error is thrown next.
            try? FileManager.default.removeItem(atPath: temporaryPath)
            throw .writeFailed(path: path)
        }

        guard Darwin.rename(temporaryPath, path) == 0 else {
            // The cleanup error is ignored on purpose. The real error is thrown next.
            try? FileManager.default.removeItem(atPath: temporaryPath)
            throw .writeFailed(path: path)
        }
    }
}
