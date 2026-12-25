// needs: swift
// run: swift test --package-path ClerkKit --filter SettingsMessageTests
//
// Acceptance tests of CLERK-001-T09-SUB2. Protected: the developer does not change this file.

import ClerkApp
import ClerkModel
import ClerkStorage
import Foundation
import Testing

@MainActor
@Suite struct SettingsMessageTests {

    @Test func eachErrorHasAMessage() {
        let other = UUID()
        #expect(SettingsModel.message(for: .missingFields([.name, .ingestFolder, .archiveRoot]))
            == "Choose a name, an ingest folder, and an archive root.")
        #expect(SettingsModel.message(for: .missingFields([.archiveRoot])) == "Choose an archive root.")
        #expect(SettingsModel.message(for: .invalidName(.empty)) == ProfileNameError.empty.message)
        #expect(SettingsModel.message(for: .profileNotFound(other)) == "The profile no longer exists.")
        #expect(SettingsModel.message(for: .writeFailed(path: "/x/settings.json"))
            == "The settings cannot be saved in /x/settings.json.")
        #expect(SettingsModel.message(for: .readFailed(path: "/x/settings.json"))
            == "The settings cannot be read from /x/settings.json.")
        #expect(SettingsModel.message(for: .folderBookmarkFailed(.folderNotAvailable(path: "/x")))
            == "PDFiling Clerk cannot use that folder. Choose it again.")
        #expect(SettingsModel.message(for: .linkRefused(.selfLink)) == "That link is not allowed.")
        let block = FolderLayoutBlock(rule: .ingestSameAsIngest, isReversed: false, otherProfileID: other, otherProfileName: "Work")
        #expect(SettingsModel.message(for: .folderLayoutBlocked([block, block])) == block.message + " " + block.message)
    }
}
