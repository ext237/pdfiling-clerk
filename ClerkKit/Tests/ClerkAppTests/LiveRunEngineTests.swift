// needs: swift
// run: swift test --package-path ClerkKit --filter LiveRunEngineTests
//
// Acceptance tests of CLERK-006-T04-SUB4. Protected: the developer does not change this file.
// Covers CLERK-006-R03, CLERK-006-R26, CLERK-007-R19. No test sends a request to Ollama.

import ClerkApp
import ClerkEngine
import ClerkModel
import ClerkStorage
import Foundation
import Testing

@Suite struct LiveRunEngineTests {

    private struct Folders {
        let root: URL
        var container: URL { root.appendingPathComponent("Container") }
        var inbox: URL { root.appendingPathComponent("Inbox") }
        var archive: URL { root.appendingPathComponent("Archive") }

        init() throws {
            root = FileManager.default.temporaryDirectory
                .appendingPathComponent("LiveRunEngineTests-\(UUID().uuidString)", isDirectory: true)
            for url in [container, inbox, archive] {
                try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            }
        }

        func remove() {
            try? FileManager.default.removeItem(at: root)
        }

        /// Writes a file that the scan counts: a `.pdf` with a modification time one hour ago.
        func addPdf(_ name: String) throws {
            let url = inbox.appendingPathComponent(name)
            try Data("%PDF-1.4\n".utf8).write(to: url)
            try FileManager.default.setAttributes(
                [.modificationDate: Date().addingTimeInterval(-3_600)], ofItemAtPath: url.path)
        }

        func saveProfile(name: String = "Home") async throws {
            let bookmarks = FolderBookmarks()
            let draft = ProfileDraft(
                name: name, ingestFolder: try bookmarks.folderRef(for: inbox),
                archiveRoot: try bookmarks.folderRef(for: archive), linkedProfileID: nil)
            _ = try await SettingsStore(containerURL: container).addProfile(draft)
        }
    }

    @Test func noSavedProfileGivesAnEmptyPlanAndNoProfileEnabled() async throws {
        let folders = try Folders()
        defer { folders.remove() }
        let engine = LiveRunEngine(containerURL: folders.container, watch: false)

        let plan = await engine.prepare()
        let cause = await engine.run(onEvent: { _ in })

        #expect(plan == RunPlan(waiting: 0, banner: nil))
        #expect(cause == .noProfileEnabled)
    }

    @Test func prepareCountsTheQueueOfTheSavedProfiles() async throws {
        let folders = try Folders()
        defer { folders.remove() }
        try await folders.saveProfile()
        try folders.addPdf("a.pdf")
        try folders.addPdf("b.pdf")

        let plan = await LiveRunEngine(containerURL: folders.container).prepare()

        #expect(plan == RunPlan(waiting: 2, banner: nil))
    }

    @Test func aRunWithAnEmptyQueueFinishesAndReleasesTheLock() async throws {
        let folders = try Folders()
        defer { folders.remove() }
        try await folders.saveProfile()
        let engine = LiveRunEngine(containerURL: folders.container, watch: false)

        _ = await engine.prepare()
        let cause = await engine.run(onEvent: { _ in })

        #expect(cause == .finished)
        #expect(RunLock.currentHolder(containerURL: folders.container) == nil)
    }

    @Test func folderBannerNamesTheProfiles() {
        #expect(LiveRunEngine.folderBanner([]) == nil)
        #expect(LiveRunEngine.folderBanner(["Work"])
            == "PDFiling Clerk cannot open the folders of Work. Choose the folders again in Settings.")
        #expect(LiveRunEngine.folderBanner(["Work", "Home"])
            == "PDFiling Clerk cannot open the folders of Work, Home. Choose the folders again in Settings.")
    }
}
