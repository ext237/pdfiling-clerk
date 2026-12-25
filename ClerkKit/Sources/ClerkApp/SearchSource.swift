import ClerkIndex
import Foundation
import Observation

/// The profiles and folders that the search filters offer, and the archive root of each available profile.
public struct SearchSource: Sendable {
    /// The profiles, by name.
    public var profiles: [ProfileChoice]
    /// The folder names, sorted.
    public var folders: [String]
    /// The archive root of each profile whose archive is available.
    public var roots: [UUID: URL]

    public init(profiles: [ProfileChoice], folders: [String], roots: [UUID: URL]) {
        self.profiles = profiles
        self.folders = folders
        self.roots = roots
    }
}
