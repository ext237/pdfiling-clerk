import ClerkIndex
import Foundation
import Observation

/// One choice of the profile filter of the Filing Log.
public struct ProfileChoice: Equatable, Identifiable, Sendable {
    /// The profile ID.
    public let id: UUID
    /// The profile name.
    public let name: String

    public init(id: UUID, name: String) {
        self.id = id
        self.name = name
    }
}
