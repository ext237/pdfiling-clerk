import ClerkApp
import ClerkEngine
import ClerkStorage
import Foundation
import Testing

@Suite struct ScheduledCheckGateTests {
    private static let holder = RunLockHolder(holder: "app", processID: 42, startedAt: Date(timeIntervalSince1970: 0))

    @Test func anOpenAppThatIsOffStopsTheCheck() {
        for state in [ProcessingState.off, .pausing] {
            #expect(ScheduledCheckGate.beforeProfiles(appOpen: true, state: state, lockHolder: nil) == .appIsOff)
            #expect(ScheduledCheckGate.beforeProfiles(appOpen: true, state: state, lockHolder: Self.holder) == .appIsOff)
        }
    }

    @Test func aHeldLockStopsTheCheck() {
        #expect(ScheduledCheckGate.beforeProfiles(appOpen: true, state: .on, lockHolder: Self.holder)
            == .locked(holder: "app"))
        #expect(ScheduledCheckGate.beforeProfiles(appOpen: false, state: .off, lockHolder: Self.holder)
            == .locked(holder: "app"))
    }

    @Test func aClosedAppWithNoLockGoesOn() {
        #expect(ScheduledCheckGate.beforeProfiles(appOpen: false, state: .off, lockHolder: nil) == nil)
        #expect(ScheduledCheckGate.beforeProfiles(appOpen: false, state: .on, lockHolder: nil) == nil)
        #expect(ScheduledCheckGate.beforeProfiles(appOpen: true, state: .on, lockHolder: nil) == nil)
    }

    @Test func afterScanNeedsAWatchedProfileAndAPDF() {
        #expect(ScheduledCheckGate.afterScan(watchedProfiles: 0, waitingPDFs: 3) == .nothingWatched)
        #expect(ScheduledCheckGate.afterScan(watchedProfiles: 2, waitingPDFs: 0) == .idle)
        #expect(ScheduledCheckGate.afterScan(watchedProfiles: 1, waitingPDFs: 1) == .file)
    }

    @Test func exitCodesFollowTheStopCause() {
        #expect(ScheduledCheckGate.exitCode(for: .finished) == 0)
        #expect(ScheduledCheckGate.exitCode(for: .paused) == 0)
        #expect(ScheduledCheckGate.exitCode(for: .noProfileEnabled) == 0)
        #expect(ScheduledCheckGate.exitCode(for: .lockHeld(nil)) == 2)
        #expect(ScheduledCheckGate.exitCode(for: .lockHeld(Self.holder)) == 2)
        #expect(ScheduledCheckGate.exitCode(for: .modelNotAvailable(modelName: "m")) == 3)
        #expect(ScheduledCheckGate.exitCode(for: .logUnwritable(profileName: "Home")) == 4)
        #expect(ScheduledCheckGate.exitCode(for: .diskFull) == 4)
    }

    @Test func skipLinesNameTheReason() {
        #expect(ScheduledCheckGate.skipLine(.appIsOff) == "Skipped: the app is open and processing is off.")
        #expect(ScheduledCheckGate.skipLine(.locked(holder: "app")) == "Skipped: app is filing.")
        #expect(ScheduledCheckGate.skipLine(.locked(holder: nil)) == "Skipped: another run is filing.")
        #expect(ScheduledCheckGate.skipLine(.nothingWatched) == "Skipped: no profile watches its folder.")
        #expect(ScheduledCheckGate.skipLine(.idle) == "Skipped: no PDF waits.")
        #expect(ScheduledCheckGate.skipLine(.file) == nil)
    }
}
