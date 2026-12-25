import ClerkIndex
import Foundation
import Observation

/// Where the file of a search result is.
public enum HitLocation: Equatable, Sendable {
    /// The file, in an open archive.
    case file(URL)
    /// Why it cannot be shown.
    case problem(String)
}
