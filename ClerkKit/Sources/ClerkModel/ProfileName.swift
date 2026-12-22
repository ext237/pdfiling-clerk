import Foundation

/// The rules for a profile name. CLERK-001-R03.
public enum ProfileName {

    /// The most characters that a saved name can have.
    public static let maxLength = 40

    /// Returns the saved form of `raw`, or throws the first rule that it breaks.
    ///
    /// `existingNames` holds the names of the other profiles. For a rename, the
    /// caller leaves out the name of the profile that it renames.
    public static func validate(
        _ raw: String,
        existingNames: [String]
    ) throws(ProfileNameError) -> String {

        // Remove white space and line breaks at the start and the end.
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        // Check in this order: empty, too long, duplicate.
        if trimmed.isEmpty {
            throw .empty
        }
        if trimmed.count > maxLength {
            throw .tooLong(count: trimmed.count)
        }
        for existing in existingNames
        where existing.compare(trimmed, options: [.caseInsensitive]) == .orderedSame {
            throw .duplicate(existing: existing)
        }

        return trimmed
    }
}

/// The reasons that a profile name is refused.
public enum ProfileNameError: Error, Equatable, Sendable {
    case empty
    case tooLong(count: Int)
    case duplicate(existing: String)

    /// The text that the app shows.
    public var message: String {
        switch self {
        case .empty:
            "Enter a profile name."
        case .tooLong:
            "The name can have 40 characters or fewer."
        case .duplicate(let existing):
            "A profile named \"\(existing)\" already exists."
        }
    }
}
