import Foundation

// Scaffold of CLERK-001-T06. The developer replaces each body.

/// The reasons that a new link is refused.
public enum LinkError: Error, Equatable, Sendable {
    /// The profile and the source are the same profile.
    case selfLink
    /// No profile has the source ID.
    case sourceNotFound(UUID)
    /// The source has a link of its own (CLERK-001-R15).
    case sourceHasLink(UUID)
    /// Other profiles link to the profile (CLERK-001-R24).
    case profileIsLinkedTo(UUID)
}

/// Why a stored link is not valid (CLERK-001-R25).
public enum InvalidLinkReason: String, Codable, Equatable, Sendable {
    /// The source profile does not exist.
    case missingSource = "missing_source"
    /// The source profile has a link.
    case linkedSource = "linked_source"
    /// The link is part of a loop.
    case loop = "loop"
}

/// A stored link that the repair turned off.
public struct TurnedOffLink: Equatable, Sendable {
    /// The profile whose link is now off.
    public var profileID: UUID
    /// The source ID that the stored link named.
    public var sourceID: UUID
    /// Why the link was not valid.
    public var reason: InvalidLinkReason

    /// Makes a record of a turned-off link.
    public init(profileID: UUID, sourceID: UUID, reason: InvalidLinkReason) {
        self.profileID = profileID
        self.sourceID = sourceID
        self.reason = reason
    }
}

/// The link rules of CLERK-001-R13, R15, R24, and R25.
public enum ProfileLinks {
    /// Gives the settings that the profile uses.
    public static func effectiveSettings(of profile: Profile, in profiles: [Profile]) -> ProfileSettings {
        profile.ownSettings
    }

    /// Refuses a new link from `profileID` to `sourceID`.
    public static func checkLink(
        profileID: UUID,
        to sourceID: UUID,
        in profiles: [Profile]
    ) throws(LinkError) {}

    /// Turns off each stored link that is not valid.
    public static func repair(_ profiles: [Profile]) -> (profiles: [Profile], turnedOff: [TurnedOffLink]) {
        (profiles, [])
    }
}
