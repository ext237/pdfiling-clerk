import ClerkIndex
import Foundation
import Observation

/// One choice of the profile filter of the Filing Log.
public struct ProfileChoice: Equatable, Identifiable, Sendable {
    /// The profile ID.
    public let id: UUID
    /// The profile name.
    public let name: String

    public init(id: UUID, name: String) {
        self.id = id
        self.name = name
    }
}

/// The model of the Filing Log window. CLERK-009-R32, R33, R34, R35.
@MainActor @Observable
public final class FilingLogModel {
    /// How many entries one page loads.
    public static let pageSize = 100
    /// The message when Show in Finder finds no PDF.
    public static let missingMessage = "The PDF is no longer at this location."

    /// The loaded entries, newest first.
    public private(set) var entries: [HistoryEntry] = []
    /// Whether an older page may follow.
    public private(set) var hasMore = false
    /// The profiles of the filter.
    public private(set) var profiles: [ProfileChoice] = []
    /// The search text. Set it with `setSearch`.
    public private(set) var search = ""
    /// The chosen profile, or nil for all. Set it with `setProfile`.
    public private(set) var profileID: UUID?
    /// A message for the person, or nil.
    public var message: String?

    private let history: FilingHistory?
    private let loadProfiles: @Sendable () -> [ProfileChoice]
    private let reveal: @MainActor (HistoryEntry) -> Bool

    /// Makes the model. `reveal` shows the PDF of an entry in Finder and returns false when it is not there.
    public init(
        history: FilingHistory?,
        loadProfiles: @escaping @Sendable () -> [ProfileChoice],
        reveal: @escaping @MainActor (HistoryEntry) -> Bool
    ) {
        self.history = history
        self.loadProfiles = loadProfiles
        self.reveal = reveal
    }

    /// Loads the profiles and the first page.
    public func reload() {
        fatalError("Not built yet.")
    }

    /// Sets the search and loads the first page.
    public func setSearch(_ text: String) {
        fatalError("Not built yet.")
    }

    /// Sets the profile filter and loads the first page.
    public func setProfile(_ id: UUID?) {
        fatalError("Not built yet.")
    }

    /// Loads the next page when `entry` is the last loaded entry and an older page may follow.
    public func entryAppeared(_ entry: HistoryEntry) {
        fatalError("Not built yet.")
    }

    /// Shows the PDF of `entry` in Finder, or sets `message` to `missingMessage`.
    public func showInFinder(_ entry: HistoryEntry) {
        fatalError("Not built yet.")
    }
}
