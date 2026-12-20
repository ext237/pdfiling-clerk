import ClerkModel
import Foundation

// Stub of CLERK-001-T03. The developer replaces each body. The signatures are the task contract.

/// Makes and resolves bookmark data for a folder.
package protocol BookmarkCodec: Sendable {
    /// Makes bookmark data for `folder`.
    func makeBookmark(for folder: URL) throws -> Data
    /// Resolves bookmark data to a folder URL.
    func resolve(_ bookmark: Data) throws -> ResolvedBookmark
}

/// The result of one bookmark resolution.
package struct ResolvedBookmark: Equatable, Sendable {
    /// The folder that the bookmark points to now.
    package var url: URL
    /// True when the system says that the bookmark data must be made again.
    package var isStale: Bool

    /// Makes a resolution result.
    package init(url: URL, isStale: Bool) {
        self.url = url
        self.isStale = isStale
    }
}

/// The bookmark codec of macOS, with security-scoped bookmarks.
package struct SystemBookmarkCodec: BookmarkCodec {
    /// Makes the system codec.
    package init() {}

    /// Makes security-scoped bookmark data for `folder`.
    package func makeBookmark(for folder: URL) throws -> Data {
        throw CocoaError(.featureUnsupported)
    }

    /// Resolves security-scoped bookmark data, and does not mount a volume.
    package func resolve(_ bookmark: Data) throws -> ResolvedBookmark {
        throw CocoaError(.featureUnsupported)
    }
}

/// The reasons that a selected folder cannot be saved.
public enum FolderBookmarkError: Error, Equatable, Sendable {
    /// The system could not make a bookmark. `reason` is the system message.
    case bookmarkFailed(path: String, reason: String)
    /// The new bookmark does not resolve to a folder that the app can use.
    case folderNotAvailable(path: String)
}

/// The access result of one stored bookmark.
public struct FolderResolution: Equatable, Sendable {
    /// `ready` only when each check passed.
    public var access: FolderAccess
    /// The resolved folder, or `nil` when the bookmark did not resolve.
    public var url: URL?
    /// True when the bookmark resolved but must be made again.
    public var isStale: Bool

    /// Makes a resolution.
    public init(access: FolderAccess, url: URL?, isStale: Bool) {
        self.access = access
        self.url = url
        self.isStale = isStale
    }
}

/// Makes folder references from selected folders, and checks stored bookmarks.
public struct FolderBookmarks: Sendable {
    private let codec: any BookmarkCodec

    /// Makes the service with the bookmark codec of macOS.
    public init() {
        codec = SystemBookmarkCodec()
    }

    /// Makes the service with another codec. Tests use it to make bookmark creation fail.
    package init(codec: any BookmarkCodec) {
        self.codec = codec
    }

    /// Makes the folder reference of a folder that the user selected.
    public func folderRef(for folder: URL) throws(FolderBookmarkError) -> FolderRef {
        throw .folderNotAvailable(path: folder.path)
    }

    /// Resolves a stored bookmark and checks the folder. It never writes a file.
    public func resolve(_ bookmark: Data) -> FolderResolution {
        FolderResolution(access: .ready, url: nil, isStale: false)
    }
}

/// One of the two folders of a profile.
public enum ProfileFolder: String, Sendable {
    /// The ingest folder.
    case ingestFolder = "ingest_folder"
    /// The archive root.
    case archiveRoot = "archive_root"
}
