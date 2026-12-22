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

    /// Checks one folder: the 7 folder steps of CLERK-001-R32. Returns nil at the first failed step.
    static func verifiedFolder(
        _ bookmark: Data,
        storedAccess: FolderAccess,
        folder: ProfileFolder,
        codec: any BookmarkCodec
    ) -> VerifiedFolder? {
        guard storedAccess == .ready else {
            return nil
        }

        guard let resolved = FolderBookmarks.resolvedBookmark(bookmark, codec: codec) else {
            return nil
        }
        let codecURL = resolved.url

        let didStart = codecURL.startAccessingSecurityScopedResource()
        defer {
            if didStart {
                codecURL.stopAccessingSecurityScopedResource()
            }
        }

        guard let canonical = FolderBookmarks.canonicalURL(codecURL) else {
            return nil
        }

        guard !FolderBookmarks.isInTrash(canonical) else {
            return nil
        }

        guard FolderBookmarks.isFolderAndNotLink(canonical) else {
            return nil
        }

        guard FolderBookmarks.isReachable(canonical) else {
            return nil
        }

        guard FolderBookmarks.opensWithOpendir(canonical) else {
            return nil
        }

        return VerifiedFolder(folder: folder, url: codecURL, canonicalURL: canonical)
    }

    /// Checks both folders of `profile` with the bookmark codec of macOS.
    public static func verify(_ profile: Profile) -> FolderVerification {
        verify(profile, codec: SystemBookmarkCodec())
    }

    /// Checks both folders of `profile` with the given codec. Tests use it.
    package static func verify(_ profile: Profile, codec: any BookmarkCodec) -> FolderVerification {
        let ingest = verifiedFolder(profile.ingestFolder, storedAccess: profile.ingestAccess, folder: .ingestFolder, codec: codec)
        let archive = verifiedFolder(profile.archiveRoot, storedAccess: profile.archiveAccess, folder: .archiveRoot, codec: codec)

        if let ingest = ingest, let archive = archive {
            return .ready(profileID: profile.profileID, ingest: ingest, archive: archive)
        } else {
            var failedFolders: [ProfileFolder] = []
            if ingest == nil {
                failedFolders.append(.ingestFolder)
            }
            if archive == nil {
                failedFolders.append(.archiveRoot)
            }
            return .refused(profileID: profile.profileID, failedFolders: failedFolders)
        }
    }
}
