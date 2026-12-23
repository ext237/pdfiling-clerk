import ClerkModel
import Foundation

/// The profiles of one run, made from the saved profiles.
public struct RunSetup: Sendable {
    /// The enabled profiles whose two folders open, in the saved order.
    public let profiles: [RunProfile]
    /// The Ollama address of each profile of `profiles`, by profile ID.
    public let ollamaAddresses: [UUID: URL]
    /// The names of the enabled profiles whose ingest folder or archive root does not open.
    public let needFolderAccess: [String]

    public init(profiles: [RunProfile], ollamaAddresses: [UUID: URL], needFolderAccess: [String]) {
        self.profiles = profiles
        self.ollamaAddresses = ollamaAddresses
        self.needFolderAccess = needFolderAccess
    }

    /// Makes the run setup of `saved`.
    /// - Parameters:
    ///   - saved: the saved profiles, enabled or not.
    ///   - open: opens a folder bookmark and gives its URL, or nil when the folder does not open.
    public static func make(from saved: [Profile], open: (Data) -> URL?) -> RunSetup {
        RunSetup(profiles: [], ollamaAddresses: [:], needFolderAccess: [])
    }
}
