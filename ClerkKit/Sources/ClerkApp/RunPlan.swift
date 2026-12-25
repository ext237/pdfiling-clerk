import ClerkEngine
import Foundation
import Observation

/// What the app model needs before a run.
public struct RunPlan: Equatable, Sendable {
    /// The PDFs that wait in the queue.
    public let waiting: Int
    /// A banner to show before the run, such as the profiles whose folders do not open, or nil.
    public let banner: String?

    public init(waiting: Int, banner: String?) {
        self.waiting = waiting
        self.banner = banner
    }
}
