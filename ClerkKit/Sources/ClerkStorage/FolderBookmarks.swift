import ClerkModel
import Darwin
import Foundation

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

    /// Makes security-scoped bookmark data for `folder`. Each system error passes up unchanged.
    package func makeBookmark(for folder: URL) throws -> Data {
        try folder.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
    }

    /// Resolves security-scoped bookmark data, and does not mount a volume.
    /// A folder on a volume that is not mounted makes the resolution fail (CLERK-001-R29).
    package func resolve(_ bookmark: Data) throws -> ResolvedBookmark {
        var isStale = false
        let url = try URL(
            resolvingBookmarkData: bookmark,
            options: [.withSecurityScope, .withoutMounting],
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        )
        return ResolvedBookmark(url: url, isStale: isStale)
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
    /// The new bookmark must resolve to `ready`, so a folder in the Trash is never saved (CLERK-001-R29).
    /// The path of the reference is the canonical `realpath` form of the resolved folder.
    public func folderRef(for folder: URL) throws(FolderBookmarkError) -> FolderRef {
        let bookmark: Data
        do {
            bookmark = try codec.makeBookmark(for: folder)
        } catch {
            throw .bookmarkFailed(path: folder.path, reason: error.localizedDescription)
        }

        let resolution = resolve(bookmark)
        guard resolution.access == .ready, let resolvedURL = resolution.url else {
            throw .folderNotAvailable(path: folder.path)
        }
        return FolderRef(bookmark: bookmark, path: resolvedURL.path, access: .ready)
    }

    /// Resolves a stored bookmark and checks the folder. It never writes a file.
    ///
    /// The result is `ready` only when each check passes, in this order:
    /// 1. The codec resolves the bookmark.
    /// 2. No path component of the canonical folder path is `.Trash` or `.Trashes`.
    /// 3. The folder is a folder and not a symbolic link.
    /// 4. The folder is reachable.
    /// 5. `opendir` opens the folder.
    ///
    /// Each other result is `needs_folder_access` with no URL and `isStale` false.
    public func resolve(_ bookmark: Data) -> FolderResolution {
        let refused = FolderResolution(access: .needsFolderAccess, url: nil, isStale: false)

        // Checks 1 and 2 use only the bookmark data and the path string.
        guard let resolved = Self.resolvedBookmark(bookmark, codec: codec),
            let canonical = Self.canonicalURL(resolved.url),
            !Self.isInTrash(canonical)
        else {
            return refused
        }

        // Checks 3 to 5 touch the folder, so they run inside the security scope.
        guard Self.passesFolderChecks(canonical, scopedURL: resolved.url) else {
            return refused
        }
        return FolderResolution(access: .ready, url: canonical, isStale: resolved.isStale)
    }

    // MARK: - Folder checks

    /// Check 1: resolves the bookmark data, or returns `nil` when the codec throws.
    /// The bookmark data is untrusted, so each codec error means that the folder needs access.
    static func resolvedBookmark(_ bookmark: Data, codec: any BookmarkCodec) -> ResolvedBookmark? {
        do {
            return try codec.resolve(bookmark)
        } catch {
            // The error is not passed up on purpose. The caller reports `needs_folder_access`.
            return nil
        }
    }

    /// Gives the canonical URL of `url` from `realpath(3)`, such as `/private/var/...` for `/var/...`.
    /// Returns `nil` when `realpath` fails, so the check fails.
    static func canonicalURL(_ url: URL) -> URL? {
        let canonicalPath: String? = url.withUnsafeFileSystemRepresentation { path in
            guard let path, let resolvedPath = realpath(path, nil) else {
                return nil
            }
            defer { free(resolvedPath) }
            return String(cString: resolvedPath)
        }
        return canonicalPath.map { URL(fileURLWithPath: $0, isDirectory: true) }
    }

    /// Check 2: true when a path component is `.Trash` or `.Trashes`, compared without case.
    /// A user folder with one of these names is also refused. Its path looks the same as a Trash folder.
    static func isInTrash(_ url: URL) -> Bool {
        url.pathComponents.contains { component in
            component.caseInsensitiveCompare(".Trash") == .orderedSame
                || component.caseInsensitiveCompare(".Trashes") == .orderedSame
        }
    }

    /// Runs checks 3 to 5 inside the security scope of `scopedURL`.
    /// In the App Sandbox, these checks work only while the scope is active.
    /// The return value of the start is not a check: outside the sandbox it is false for a folder that opens.
    static func passesFolderChecks(_ canonical: URL, scopedURL: URL) -> Bool {
        let isScopeStarted = scopedURL.startAccessingSecurityScopedResource()
        defer {
            if isScopeStarted {
                scopedURL.stopAccessingSecurityScopedResource()
            }
        }
        return isFolderAndNotLink(canonical) && isReachable(canonical) && opensWithOpendir(canonical)
    }

    /// Check 3: true when the resource values say that `url` is a folder and not a symbolic link.
    /// A missing value or a thrown error fails the check.
    static func isFolderAndNotLink(_ url: URL) -> Bool {
        do {
            let values = try url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
            guard let isDirectory = values.isDirectory, let isSymbolicLink = values.isSymbolicLink else {
                return false
            }
            return isDirectory && !isSymbolicLink
        } catch {
            // The error is not passed up on purpose. A folder that cannot be read needs access.
            return false
        }
    }

    /// Check 4: true when the system says that `url` is reachable. A thrown error fails the check.
    static func isReachable(_ url: URL) -> Bool {
        do {
            return try url.checkResourceIsReachable()
        } catch {
            // The error is not passed up on purpose. A folder that is not reachable needs access.
            return false
        }
    }

    /// Check 5: true when `opendir` opens the folder. The handle closes at once.
    /// The folder contents are never listed.
    static func opensWithOpendir(_ url: URL) -> Bool {
        url.withUnsafeFileSystemRepresentation { path in
            guard let path, let handle = opendir(path) else {
                return false
            }
            closedir(handle)
            return true
        }
    }
}

/// One of the two folders of a profile.
public enum ProfileFolder: String, Sendable {
    /// The ingest folder.
    case ingestFolder = "ingest_folder"
    /// The archive root.
    case archiveRoot = "archive_root"
}
