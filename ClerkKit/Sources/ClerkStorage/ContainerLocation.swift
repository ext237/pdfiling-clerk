import Foundation

/// Finds the App Group container that the app and `clerk` share. CLERK-ADR-003.
public enum ContainerLocation {
    /// The App Group identifier in the entitlements of each executable. The prefix is the Team ID.
    public static let appGroupID = "7MB49AX4CU.app.pdfilingclerk"

    /// The container URL, or nil when the system gives none.
    public static func url() -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }
}
