import Foundation

/// Keeps the security scope of the folders of a run open until the run ends.
/// In the App Sandbox a folder from a bookmark can be read only while its scope is started.
public final class FolderAccessSession: @unchecked Sendable {
    private let bookmarks: FolderBookmarks
    private let lock = NSLock()
    private var started: [URL] = []

    /// Makes a session that resolves with `bookmarks`.
    public init(bookmarks: FolderBookmarks = FolderBookmarks()) {
        self.bookmarks = bookmarks
    }

    /// Starts the scope of `bookmark`, and returns the canonical folder URL.
    /// Returns nil when the folder is not `ready` (CLERK-001 folder checks).
    public func open(_ bookmark: Data) -> URL? {
        let resolution = bookmarks.resolve(bookmark)
        guard resolution.access == .ready, let canonical = resolution.url else {
            return nil
        }
        var isStale = false
        if let scoped = try? URL(
            resolvingBookmarkData: bookmark, options: [.withSecurityScope, .withoutMounting],
            relativeTo: nil, bookmarkDataIsStale: &isStale),
            scoped.startAccessingSecurityScopedResource() {
            lock.withLock { started.append(scoped) }
        }
        return canonical
    }

    /// Stops each scope that `open` started. A second call does nothing.
    public func close() {
        let urls = lock.withLock {
            let urls = started
            started = []
            return urls
        }
        urls.forEach { $0.stopAccessingSecurityScopedResource() }
    }

    deinit {
        close()
    }
}
