// needs: swift
// run: swift test --package-path ClerkKit --filter RunSetupTests
//
// Acceptance tests of CLERK-006-T04-SUB1. Protected: the developer does not change this file.
// Covers CLERK-006-R03, CLERK-001-R12.

import ClerkEngine
import ClerkModel
import Foundation
import Testing

@Suite struct RunSetupTests {

    private static func profile(
        _ name: String, enabled: Bool = true, linkedTo: UUID? = nil, model: String? = "qwen3:8b"
    ) -> Profile {
        let id = UUID()
        var settings = ProfileSettings.defaults(profileID: id)
        settings.ollamaModel = model
        settings.text = TextSettings(ocrPageLimit: 7, firstPages: 2, readableThreshold: 120)
        return Profile(
            profileID: id, name: name,
            ingestFolder: Data("in-\(name)".utf8), ingestFolderPath: "/Volumes/A/\(name)/In", ingestAccess: .ready,
            archiveRoot: Data("ar-\(name)".utf8), archiveRootPath: "/Volumes/A/\(name)/Archive", archiveAccess: .ready,
            enabled: enabled, linkedProfileID: linkedTo, ownSettings: settings)
    }

    /// Opens each bookmark as `/opened/<bookmark text>`, except the names in `closed`.
    private static func opener(closed: Set<String> = []) -> (Data) -> URL? {
        { data in
            let text = String(decoding: data, as: UTF8.self)
            return closed.contains(text) ? nil : URL(fileURLWithPath: "/opened/\(text)")
        }
    }

    @Test func enabledProfilesBecomeRunProfiles() throws {
        let home = Self.profile("Home")
        let off = Self.profile("Off", enabled: false)

        let setup = RunSetup.make(from: [home, off], open: Self.opener())

        #expect(setup.profiles.count == 1)
        #expect(setup.needFolderAccess.isEmpty)
        let run = try #require(setup.profiles.first)
        #expect(run.name == "Home")
        #expect(run.modelName == "qwen3:8b")
        #expect(run.scan == ScanProfile(
            profileID: home.profileID, ingestFolder: URL(fileURLWithPath: "/opened/in-Home"),
            archiveRoot: URL(fileURLWithPath: "/opened/ar-Home")))
        #expect(run.pipeline.ingestFolder == URL(fileURLWithPath: "/opened/in-Home"))
        #expect(run.pipeline.archiveRoot == URL(fileURLWithPath: "/opened/ar-Home"))
        #expect(run.pipeline.categories == home.ownSettings.categories)
        #expect(run.pipeline.ocrPageLimit == 7)
        #expect(run.pipeline.firstPages == 2)
        #expect(run.pipeline.otherProfileFolders == [
            URL(fileURLWithPath: "/Volumes/A/Off/In"), URL(fileURLWithPath: "/Volumes/A/Off/Archive"),
        ])
        #expect(setup.ollamaAddresses == [home.profileID: URL(string: "http://localhost:11434")])
    }

    @Test func aLinkedProfileUsesTheSettingsOfItsSource() throws {
        let source = Self.profile("Source", model: "llama3.2:3b")
        let linked = Self.profile("Linked", linkedTo: source.profileID, model: nil)

        let setup = RunSetup.make(from: [source, linked], open: Self.opener())

        #expect(setup.profiles.map(\.name) == ["Source", "Linked"])
        let run = try #require(setup.profiles.last)
        #expect(run.modelName == "llama3.2:3b")
        #expect(run.pipeline.categories == source.ownSettings.categories)
    }

    @Test func aFolderThatDoesNotOpenKeepsTheProfileOut() {
        let home = Self.profile("Home")
        let work = Self.profile("Work")

        let setup = RunSetup.make(from: [home, work], open: Self.opener(closed: ["ar-Work"]))

        #expect(setup.profiles.map(\.name) == ["Home"])
        #expect(setup.needFolderAccess == ["Work"])
        #expect(setup.ollamaAddresses.keys.sorted() == [home.profileID])
    }

    @Test func aMissingModelOrABadAddressGivesAnEmptyModelOrNoAddress() throws {
        var home = Self.profile("Home", model: nil)
        home.ownSettings.ollamaAddress = "http://example.com:11434"

        let setup = RunSetup.make(from: [home], open: Self.opener())

        let run = try #require(setup.profiles.first)
        #expect(run.modelName.isEmpty)
        #expect(setup.ollamaAddresses.isEmpty)
    }
}
