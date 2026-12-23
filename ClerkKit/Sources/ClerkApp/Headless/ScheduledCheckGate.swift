import ClerkEngine
import ClerkStorage
import Foundation

/// Why a scheduled check files nothing, or that it files.
public enum CheckDecision: Equatable, Sendable {
    /// The app is open and processing is off or pausing. CLERK-011-R10.
    case appIsOff
    /// Another process holds the run lock. CLERK-011-R11.
    case locked(holder: String?)
    /// No enabled profile has background watching on.
    case nothingWatched
    /// No watched ingest folder has a PDF. CLERK-011-R12.
    case idle
    /// The check files the waiting PDFs.
    case file
}

/// The rules of a scheduled check. CLERK-011-R09 to R12.
public enum ScheduledCheckGate {
    /// The decision from the shared state and the run lock, before the profiles are read.
    /// Nil means: read the profiles, then call `afterScan`.
    public static func beforeProfiles(appOpen: Bool, state: ProcessingState, lockHolder: RunLockHolder?) -> CheckDecision? {
        // If the app is open and processing is off or pausing, the check should be skipped
        if appOpen && (state == .off || state == .pausing) {
            return .appIsOff
        }
        
        // If there's a lock holder, the check should be skipped
        if let holder = lockHolder {
            return .locked(holder: holder.holder)
        }
        
        // Otherwise, proceed with reading profiles and calling afterScan
        return nil
    }

    /// The decision from the count of watched profiles and the count of PDFs that wait in their ingest folders.
    public static func afterScan(watchedProfiles: Int, waitingPDFs: Int) -> CheckDecision {
        // If no profiles are watching folders, the check should be skipped
        if watchedProfiles == 0 {
            return .nothingWatched
        }
        
        // If there are watched profiles but no PDFs waiting, the check should be skipped
        if waitingPDFs == 0 {
            return .idle
        }
        
        // Otherwise, proceed with filing the PDFs
        return .file
    }

    /// The exit code of a run that stopped for `cause`. CLERK-011-R24.
    public static func exitCode(for cause: StopCause) -> Int32 {
        switch cause {
        case .finished, .paused, .noProfileEnabled:
            return 0 // ClerkExitCode.success
        case .lockHeld:
            return 2 // ClerkExitCode.runLockHeld
        case .modelNotAvailable:
            return 3 // ClerkExitCode.modelNotAvailable
        case .logUnwritable, .diskFull:
            return 4 // ClerkExitCode.folderOrLogFailed
        }
    }

    /// The line that a scheduled check writes for `decision` when it files nothing, or nil for `.file`.
    public static func skipLine(_ decision: CheckDecision) -> String? {
        switch decision {
        case .appIsOff:
            return "Skipped: the app is open and processing is off."
        case .locked(holder: let holder):
            if let name = holder {
                return "Skipped: \(name) is filing."
            } else {
                return "Skipped: another run is filing."
            }
        case .nothingWatched:
            return "Skipped: no profile watches its folder."
        case .idle:
            return "Skipped: no PDF waits."
        case .file:
            return nil
        }
    }
}
