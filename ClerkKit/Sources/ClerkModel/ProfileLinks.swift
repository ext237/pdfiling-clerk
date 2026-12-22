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
    /// The link is followed only to a different profile that exists and has no link.
    public static func effectiveSettings(of profile: Profile, in profiles: [Profile]) -> ProfileSettings {
        guard let sourceID = profile.linkedProfileID,
            sourceID != profile.profileID,
            let source = profiles.first(where: { $0.profileID == sourceID }),
            source.linkedProfileID == nil
        else {
            return profile.ownSettings
        }
        return source.ownSettings
    }

    /// Refuses a new link from `profileID` to `sourceID`.
    /// The checks run in a fixed order, and the first error is thrown.
    public static func checkLink(
        profileID: UUID,
        to sourceID: UUID,
        in profiles: [Profile]
    ) throws(LinkError) {
        if profileID == sourceID {
            throw .selfLink
        }
        guard let source = profiles.first(where: { $0.profileID == sourceID }) else {
            throw .sourceNotFound(sourceID)
        }
        if source.linkedProfileID != nil {
            throw .sourceHasLink(sourceID)
        }
        if profiles.contains(where: { $0.linkedProfileID == profileID }) {
            throw .profileIsLinkedTo(profileID)
        }
    }

    /// Turns off each stored link that is not valid.
    /// Each link is judged against the input list, not against a half-repaired list.
    public static func repair(_ profiles: [Profile]) -> (profiles: [Profile], turnedOff: [TurnedOffLink]) {
        var links: [UUID: UUID?] = [:]
        for profile in profiles {
            // updateValue keeps a key with a nil value. A subscript assignment of nil removes the key.
            links.updateValue(profile.linkedProfileID, forKey: profile.profileID)
        }

        var repaired = profiles
        var turnedOff: [TurnedOffLink] = []
        for index in repaired.indices {
            guard let sourceID = repaired[index].linkedProfileID else {
                continue
            }
            let profileID = repaired[index].profileID
            guard let reason = invalidReason(profileID: profileID, sourceID: sourceID, links: links) else {
                continue
            }
            repaired[index].linkedProfileID = nil
            turnedOff.append(TurnedOffLink(profileID: profileID, sourceID: sourceID, reason: reason))
        }
        return (repaired, turnedOff)
    }

    // Decide why one stored link is not valid, or give nil for a valid link.
    // `links` maps each profile ID to its stored link. A key with a nil value has no link.
    private static func invalidReason(
        profileID: UUID,
        sourceID: UUID,
        links: [UUID: UUID?]
    ) -> InvalidLinkReason? {
        if isInLoop(profileID: profileID, sourceID: sourceID, links: links) {
            return .loop
        }
        guard let sourceLink = links[sourceID] else {
            return .missingSource
        }
        return sourceLink == nil ? nil : .linkedSource
    }

    // Walk the chain from the source. The walk stops after `links.count + 1` steps,
    // so a loop that does not include the profile cannot hang it (CLERK-001-S04).
    private static func isInLoop(profileID: UUID, sourceID: UUID, links: [UUID: UUID?]) -> Bool {
        var current: UUID? = sourceID
        var steps = 0
        while let id = current, steps <= links.count {
            if id == profileID {
                return true
            }
            current = links[id] ?? nil
            steps += 1
        }
        return false
    }
}
