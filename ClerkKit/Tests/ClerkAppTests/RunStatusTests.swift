// needs: swift
// run: swift test --package-path ClerkKit --filter RunStatusTests
//
// Acceptance tests of CLERK-006-T04-SUB2. Protected: the developer does not change this file.
// Covers CLERK-006-R06, CLERK-006-R07, CLERK-006-R08, CLERK-006-R20, CLERK-006-R21, CLERK-006-R25, CLERK-006-R26.

import ClerkApp
import ClerkEngine
import ClerkModel
import Foundation
import Testing

@Suite struct RunStatusTests {

    private static func moved(_ path: String, _ outcome: FilingOutcome, reason: String = "A reason.") -> RunEvent {
        let place: FilingPlace = outcome == .filed ? .category("Banks") : .reserved("needs-review")
        let decision = FilingDecision(place: place, outcome: outcome, reason: reason)
        return .moved(
            PipelineResult(destination: URL(fileURLWithPath: path), decision: decision, newCategory: nil),
            profileName: "Home")
    }

    @Test func eventsUpdateTheCurrentFileAndTheCounts() {
        var status = RunStatus()
        status.start(waiting: 3)
        #expect(status.waiting == 3)

        status.apply(.processing(fileName: "a.pdf", profileName: "Home"))
        #expect(status.currentFile == "a.pdf")
        #expect(status.currentProfile == "Home")

        status.apply(Self.moved("/Archive/Banks/2026-12-20 Chase Statement.pdf", .filed))
        status.apply(.processing(fileName: "b.pdf", profileName: "Work"))
        status.apply(Self.moved("/In/needs-review/b.pdf", .needsReview, reason: "The PDF has no readable text."))
        status.apply(.processing(fileName: "c.pdf", profileName: "Work"))
        status.apply(.keptInPlace(fileName: "c.pdf", reason: "The PDF changed during the move."))

        #expect(status.processed == 3)
        #expect(status.filed == 1)
        #expect(status.needAttention == 2)
        #expect(status.waiting == 0)
        #expect(status.currentFile == "c.pdf")
        #expect(status.currentProfile == "Work")
        #expect(status.attentionFiles == [
            AttentionFile(fileName: "b.pdf", reason: "The PDF has no readable text."),
            AttentionFile(fileName: "c.pdf", reason: "The PDF changed during the move."),
        ])
    }

    @Test func aPossibleDuplicateIsCountedAsADuplicate() {
        var status = RunStatus()
        status.start(waiting: 2)

        status.apply(Self.moved("/In/possible-duplicates/a.pdf", .possibleDuplicate))
        status.apply(.newCategory("Pets", profileName: "Home"))

        #expect(status.processed == 1)
        #expect(status.duplicates == 1)
        #expect(status.needAttention == 0)
        #expect(status.attentionFiles.isEmpty)
    }

    @Test func idleClearsTheCurrentFileAndTheWaitingCount() {
        var status = RunStatus()
        status.start(waiting: 1)
        status.apply(.processing(fileName: "a.pdf", profileName: "Home"))

        status.apply(.idle)

        #expect(status.currentFile == nil)
        #expect(status.currentProfile == nil)
        #expect(status.waiting == 0)
    }

    @Test func startClearsTheLastRunAndItsBanner() {
        var status = RunStatus()
        status.start(waiting: 1)
        status.apply(.processing(fileName: "a.pdf", profileName: "Home"))
        status.apply(.keptInPlace(fileName: "a.pdf", reason: "x"))
        status.apply(.newCategory("Pets", profileName: "Home"))
        status.stop(.diskFull)
        #expect(status.banner != nil)

        status.start(waiting: 5)

        var expected = RunStatus()
        expected.waiting = 5
        #expect(status == expected)
    }

    @Test func stopClearsTheCurrentFileAndSetsTheBanner() {
        var status = RunStatus()
        status.start(waiting: 1)
        status.apply(.processing(fileName: "a.pdf", profileName: "Home"))

        status.stop(.modelNotAvailable(modelName: "qwen3:8b"))

        #expect(status.currentFile == nil)
        #expect(status.currentProfile == nil)
        #expect(status.banner == "qwen3:8b is not available. Check that it runs, then turn Start on.")

        status.stop(.finished)
        #expect(status.banner == nil)
    }

    @Test func eachCauseHasItsBannerText() {
        #expect(RunStatus.bannerText(for: .finished) == nil)
        #expect(RunStatus.bannerText(for: .paused) == nil)
        #expect(RunStatus.bannerText(for: .noProfileEnabled) == "No profile is enabled. Turn on a profile in Settings.")
        #expect(RunStatus.bannerText(for: .lockHeld(nil))
            == "A command-line run or a scheduled check is filing. Start continues when it ends.")
        #expect(RunStatus.bannerText(for: .logUnwritable(profileName: "Home"))
            == "The log cannot be written in the ingest folder of Home. Check the folder permissions, then turn Start on.")
        #expect(RunStatus.bannerText(for: .modelNotAvailable(modelName: "qwen3:8b"))
            == "qwen3:8b is not available. Check that it runs, then turn Start on.")
        #expect(RunStatus.bannerText(for: .diskFull) == "The disk is full. Free some space, then turn Start on.")
        // Milestone 1 review: a profile with no model gets a banner that says what to do.
        #expect(RunStatus.bannerText(for: .modelNotAvailable(modelName: ""))
            == "No model is chosen for this profile. Choose a model in Settings, then turn Start on.")
    }
}
