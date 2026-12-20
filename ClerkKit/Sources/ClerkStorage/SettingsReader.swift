import ClerkModel
import Foundation

/// Reads the profiles of `settings.json`. It has no method that writes.
/// The command-line tool gets only this type.
public struct SettingsReader: Sendable {
    private let fileURL: URL

    /// Makes a reader for the settings file in `containerURL`.
    public init(containerURL: URL) {
        fileURL = containerURL.appendingPathComponent(SettingsStore.fileName)
    }

    /// The saved profiles. A missing file gives `[]`.
    public func profiles() throws(SettingsStoreError) -> [Profile] {
        try SettingsFile.readProfiles(at: fileURL)
    }
}
