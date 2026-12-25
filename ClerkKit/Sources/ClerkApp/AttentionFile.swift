import ClerkEngine
import ClerkModel
import Foundation

/// A file of the current run that needs attention. CLERK-006-R08.
public struct AttentionFile: Equatable, Sendable {
    /// The filename.
    public let fileName: String
    /// Why it needs attention.
    public let reason: String

    public init(fileName: String, reason: String) {
        self.fileName = fileName
        self.reason = reason
    }
}
