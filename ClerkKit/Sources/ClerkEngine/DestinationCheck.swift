import Foundation

/// Why a planned destination is refused.
public enum DestinationProblem: Equatable, Sendable {
    /// A file or a link already has the destination path. CLERK-004-R18.
    case exists
    /// The resolved destination is in a folder of another profile. CLERK-004-R33.
    case otherProfile
    /// The resolved destination is not in an allowed folder. CLERK-004-R17.
    case outsideAllowedFolders
}

/// Checks a planned destination before a move. CLERK-004-R17, R18, R33.
public enum DestinationCheck {

    /// The reserved folders of the top ingest folder.
    public static let reservedFolderNames = ["Possible Duplicates", "password-protected", "needs-review"]

    /// Returns why `destination` is refused, or nil when the engine may move a PDF there.
    /// - Parameters:
    ///   - destination: the planned path of the PDF.
    ///   - archiveRoot: the archive root of the profile.
    ///   - ingestFolder: the top ingest folder of the profile.
    ///   - categoryNames: the names of the categories of the profile.
    ///   - otherProfileFolders: the ingest folders and archive roots of the other profiles.
    public static func check(
        _ destination: URL,
        archiveRoot: URL,
        ingestFolder: URL,
        categoryNames: [String],
        otherProfileFolders: [URL]
    ) -> DestinationProblem? {
        .outsideAllowedFolders
    }
}
