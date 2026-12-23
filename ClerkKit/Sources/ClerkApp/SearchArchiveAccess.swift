import ClerkModel
import ClerkStorage
import Foundation

/// Opens the archive roots of the saved profiles for the Search Archive window, and keeps them open
/// until `close`. CLERK-010-R19.
final class SearchArchiveAccess: @unchecked Sendable {
    private let containerURL: URL
    private let lock = NSLock()
    private var session: FolderAccessSession?

    init(containerURL: URL) {
        self.containerURL = containerURL
    }

    /// The profiles, the folders and the open archive roots. A second call opens the roots again.
    func load() -> SearchSource {
        let profiles = (try? SettingsReader(containerURL: containerURL).profiles()) ?? []
        let next = FolderAccessSession()
        var roots: [UUID: URL] = [:]
        for profile in profiles {
            roots[profile.profileID] = next.open(profile.archiveRoot)
        }
        let old = lock.withLock {
            let old = session
            session = next
            return old
        }
        old?.close()
        let choices = profiles
            .map { ProfileChoice(id: $0.profileID, name: $0.name) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return SearchSource(profiles: choices, folders: Self.folders(profiles), roots: roots)
    }

    /// The names of the folders of each profile that are not removed, once each, sorted.
    static func folders(_ profiles: [Profile]) -> [String] {
        let names = profiles.flatMap { profile in
            profile.ownSettings.categories.filter { !$0.removed }.map(\.name)
        }
        return Set(names).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}
