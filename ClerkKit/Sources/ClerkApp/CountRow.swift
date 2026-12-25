import SwiftUI

/// One count of the main window. CLERK-006-R07.
public struct CountRow: Equatable, Sendable {
    /// The label, such as "Filed".
    public let label: String
    /// The count.
    public let value: Int

    public init(label: String, value: Int) {
        self.label = label
        self.value = value
    }
}
