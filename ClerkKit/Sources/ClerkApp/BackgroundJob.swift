import Foundation
import ServiceManagement

/// The state of the shared background job. CLERK-011 states.
public enum BackgroundJobState: Equatable, Sendable {
    case notInstalled
    case active
    case waitingForApproval
    case error
}

/// Installs and removes the background job: a LaunchAgent in the app bundle that starts
/// `scheduled-check` about once a minute. CLERK-011-R04, R06, R08.
public struct BackgroundJobControl: Sendable {
    /// Installs the job when the value is true, and removes it when false. Gives the state after.
    public let sync: @Sendable (Bool) -> BackgroundJobState

    /// Makes a control.
    public init(sync: @escaping @Sendable (Bool) -> BackgroundJobState) {
        self.sync = sync
    }

    /// The file name of the job in `Contents/Library/LaunchAgents`.
    public static let plistName = "app.pdfilingclerk.check.plist"

    /// The job of the app bundle, with `SMAppService`.
    public static let live = BackgroundJobControl { install in
        let service = SMAppService.agent(plistName: plistName)
        do {
            if install, service.status != .enabled {
                try service.register()
            } else if !install, service.status != .notRegistered, service.status != .notFound {
                try service.unregister()
            }
        } catch {
            if install, service.status != .requiresApproval {
                return .error
            }
        }
        return state(of: service.status)
    }

    /// The job state of a service status.
    static func state(of status: SMAppService.Status) -> BackgroundJobState {
        switch status {
        case .enabled:
            return .active
        case .requiresApproval:
            return .waitingForApproval
        case .notRegistered, .notFound:
            return .notInstalled
        @unknown default:
            return .error
        }
    }

    /// CLERK-011-R07: the line next to a checked watch checkbox, or nil when the job runs or is not installed.
    public static func nextStep(_ state: BackgroundJobState) -> String? {
        switch state {
        case .waitingForApproval:
            return "Allow PDFiling Clerk in System Settings > General > Login Items."
        case .error:
            return "The background check could not start. Turn the checkbox off and on again."
        case .active, .notInstalled:
            return nil
        }
    }
}
