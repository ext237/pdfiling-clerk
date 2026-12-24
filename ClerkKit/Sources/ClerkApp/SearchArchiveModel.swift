import ClerkIndex
import Foundation
import Observation

/// The profiles and folders that the search filters offer, and the archive root of each available profile.
public struct SearchSource: Sendable {
    /// The profiles, by name.
    public var profiles: [ProfileChoice]
    /// The folder names, sorted.
    public var folders: [String]
    /// The archive root of each profile whose archive is available.
    public var roots: [UUID: URL]

    public init(profiles: [ProfileChoice], folders: [String], roots: [UUID: URL]) {
        self.profiles = profiles
        self.folders = folders
        self.roots = roots
    }
}

/// The model of the Search Archive window. CLERK-010-R01, R02, R03, R09, R10, R12, R13, R19, R20.
@MainActor @Observable
public final class SearchArchiveModel {
    /// The message when no PDF matches. CLERK-010-R20.
    public static let noMatchMessage = "No documents match. Check the spelling, or remove a filter."
    /// The message when a result's file is gone. CLERK-010-R13.
    public static let movedMessage = "This file was moved or deleted outside PDFiling Clerk. The next run updates the index."

    /// The results of the last search.
    public private(set) var hits: [SearchHit] = []
    /// Whether a search has finished, so an empty list means no match.
    public private(set) var searched = false
    /// The profiles and folders of the filters.
    public private(set) var source = SearchSource(profiles: [], folders: [], roots: [:])
    /// The query text.
    public var text = ""
    /// The chosen profiles, or empty for each.
    public var profileIDs: Set<UUID> = []
    /// The chosen folders, or empty for each.
    public var categories: Set<String> = []
    /// A message for the person, or nil.
    public var message: String?

    private let index: ArchiveIndex?
    private let loadSource: @Sendable () -> SearchSource

    /// Makes the model. `loadSource` gives the profiles, the folders and the open archive roots.
    public init(index: ArchiveIndex?, loadSource: @escaping @Sendable () -> SearchSource) {
        self.index = index
        self.loadSource = loadSource
    }

    /// Reloads the profiles, the folders and the archive roots.
    public func reload() {
        source = loadSource()
    }

    /// The query of the current text and filters.
    public var query: SearchQuery {
        SearchQuery(text: text, profileIDs: profileIDs, categories: categories)
    }

    /// Runs the search off the main thread, and shows its results.
    public func runSearch() async {
        guard let index else {
            hits = []
            searched = true
            return
        }
        let query = query
        let found = await Task.detached { (try? index.search(query)) ?? [] }.value
        guard query == self.query else {
            return
        }
        hits = found
        searched = true
    }

    /// Turns `id` on or off in the profile filter.
    public func toggleProfile(_ id: UUID) {
        if profileIDs.contains(id) { profileIDs.remove(id) } else { profileIDs.insert(id) }
    }

    /// Turns `name` on or off in the folder filter.
    public func toggleFolder(_ name: String) {
        if categories.contains(name) { categories.remove(name) } else { categories.insert(name) }
    }

    /// The name of the profile of `hit`.
    public func profileName(_ hit: SearchHit) -> String {
        source.profiles.first { $0.id == hit.entry.profileID }?.name ?? ""
    }

    /// Where the file of `hit` is, or why it cannot be shown. It changes nothing. CLERK-010-R13, R19.
    public func locate(_ hit: SearchHit) -> HitLocation {
        guard let root = source.roots[hit.entry.profileID] else {
            return .problem("The archive of \(profileName(hit)) is not available.")
        }
        let url = root.appendingPathComponent(hit.entry.archivePath)
        guard FileManager.default.fileExists(atPath: url.path) else {
            return .problem(Self.movedMessage)
        }
        return .file(url)
    }

    /// The file of `hit` for an action, or nil with `message` set.
    public func fileURL(_ hit: SearchHit) -> URL? {
        switch locate(hit) {
        case .file(let url):
            return url
        case .problem(let text):
            message = text
            return nil
        }
    }
}

/// Where the file of a search result is.
public enum HitLocation: Equatable, Sendable {
    /// The file, in an open archive.
    case file(URL)
    /// Why it cannot be shown.
    case problem(String)
}
