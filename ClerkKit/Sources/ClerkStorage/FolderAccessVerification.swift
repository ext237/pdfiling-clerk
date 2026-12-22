import ClerkModel
import Foundation

/// One folder of a profile that passed the access check.
public struct VerifiedFolder: Equatable, Sendable {
    /// Which folder of the profile this is.
    public var folder: ProfileFolder
    /// The URL exactly as the bookmark codec returned it. It carries the security scope.
    /// Start the security scope on this URL, not on `canonicalURL`.
    public var url: URL
    /// The `realpath` form of `url`. Use it to compare and to show paths.
    public var canonicalURL: URL

    /// Makes a verified folder.
    public init(folder: ProfileFolder, url: URL, canonicalURL: URL) {
        self.folder = folder
        self.url = url
        self.canonicalURL = canonicalURL
    }
}

/// The result of the access check before one PDF (CLERK-001-R32).
public enum FolderVerification: Equatable, Sendable {
    /// Both folders passed. The engine can start the PDF.
    case ready(profileID: UUID, ingest: VerifiedFolder, archive: VerifiedFolder)
    /// One or both folders failed. The engine skips the profile.
    case refused(profileID: UUID, failedFolders: [ProfileFolder])
}

extension FolderAccess {

    /// Checks both folders of `profile` with the bookmark codec of macOS.
    public static func verify(_ profile: Profile) -> FolderVerification {
        verify(profile, codec: SystemBookmarkCodec())
    }

    /// Checks both folders of `profile` with the given codec. Tests use it.
    /// Stub of the task author. CLERK-001-T04 replaces the body.
    package static func verify(_ profile: Profile, codec: any BookmarkCodec) -> FolderVerification {
        .refused(profileID: profile.profileID, failedFolders: [.ingestFolder, .archiveRoot])
    }
}
