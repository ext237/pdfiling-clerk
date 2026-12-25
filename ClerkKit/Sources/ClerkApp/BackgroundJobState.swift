import Foundation
import ServiceManagement

/// The state of the shared background job. CLERK-011 states.
public enum BackgroundJobState: Equatable, Sendable {
    case notInstalled
    case active
    case waitingForApproval
    case error
}
