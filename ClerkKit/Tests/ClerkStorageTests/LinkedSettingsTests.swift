// needs: swift
// run: swift test --package-path ClerkKit --filter LinkedSettingsTests
//
// Acceptance tests of CLERK-001-T06. Protected: the developer does not change this file.
// Covers CLERK-001-R13, CLERK-001-R14, CLERK-001-R15, CLERK-001-R24, CLERK-001-R25, CLERK-001-S04.
// Automates CLERK-001-Q09 steps 1 and 3, and CLERK-001-Q11.

import ClerkModel
import ClerkStorage
import Foundation
import Testing

@Suite struct LinkedSettingsTests {

    // Make a draft with test folders and no link.
    static func draft(_ name: String, linkedTo source: UUID? = nil) -> ProfileDraft {
        ProfileDraft(
            name: name,
            ingestFolder: FolderRef(bookmark: Data([1]), path: "/Users/test/\(name)/In", access: .ready),
            archiveRoot: FolderRef(bookmark: Data([2]), path: "/Users/test/\(name)/Out", access: .ready),
            linkedProfileID: source
        )
    }

    // Make a stored profile with a marker in its settings, so that each profile has other settings.
    static func storedProfile(id: UUID, name: String, link: UUID?, marker: Int) -> Profile {
        var settings = ProfileSettings.defaults(profileID: id)
        settings.text.firstPages = marker
        return Profile(
            profileID: id,
            name: name,
            ingestFolder: Data([1]),
            ingestFolderPath: "/Users/test/\(name)/In",
            ingestAccess: .ready,
            archiveRoot: Data([2]),
            archiveRootPath: "/Users/test/\(name)/Out",
            archiveAccess: .ready,
            enabled: true,
            linkedProfileID: link,
            ownSettings: settings
        )
    }

    // Write profiles straight to settings.json, as a damaged or edited file.
    static func writeStored(_ profiles: [Profile], to container: TemporaryContainer) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let file = SettingsFile(schemaVersion: SettingsFile.currentSchemaVersion, profiles: profiles)
        try encoder.encode(file).write(to: container.settingsFile)
    }

    // MARK: - Examples

    @Test func linkedProfileUsesSourceSettingsAtOnce() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let store = SettingsStore(containerURL: container.url)
        let personal = try await store.addProfile(Self.draft("Personal"))
        let work = try await store.addProfile(Self.draft("Work"))

        let linked = try await store.setLink(profileID: work.profileID, to: personal.profileID)
        #expect(linked.linkedProfileID == personal.profileID)
        #expect(linked.ingestFolderPath == "/Users/test/Work/In")
        #expect(linked.archiveRootPath == "/Users/test/Work/Out")

        var changed = personal.ownSettings
        changed.text.firstPages = 5
        changed.mode = .online
        changed.watchInBackground = true
        changed.categories[0].checked = false
        _ = try await store.updateOwnSettings(profileID: personal.profileID, to: changed)

        #expect(try await store.effectiveSettings(profileID: work.profileID) == changed)
        #expect(try await store.effectiveSettings(profileID: personal.profileID) == changed)
        let storedWork = try #require(await store.profiles.first { $0.profileID == work.profileID })
        #expect(storedWork.ownSettings == work.ownSettings)

        // The command-line tool reads the same link and the same settings.
        let fromReader = try SettingsReader(containerURL: container.url).profiles()
        let readerWork = try #require(fromReader.first { $0.profileID == work.profileID })
        #expect(readerWork.linkedProfileID == personal.profileID)
        #expect(ProfileLinks.effectiveSettings(of: readerWork, in: fromReader) == changed)

        // Turning off the link gives the own settings back. CLERK-001-T07 adds the copy of R27.
        let unlinked = try await store.setLink(profileID: work.profileID, to: nil)
        #expect(unlinked.linkedProfileID == nil)
        #expect(try await store.effectiveSettings(profileID: work.profileID) == work.ownSettings)
    }

    @Test func linkToLinkedOrLinkedToProfileIsRefused() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let store = SettingsStore(containerURL: container.url)
        let personal = try await store.addProfile(Self.draft("Personal"))
        let work = try await store.addProfile(Self.draft("Work"))
        let taxes = try await store.addProfile(Self.draft("Taxes"))
        _ = try await store.setLink(profileID: work.profileID, to: personal.profileID)
        let before = try Data(contentsOf: container.settingsFile)
        let unknown = UUID()

        await #expect(throws: SettingsStoreError.linkRefused(.sourceHasLink(work.profileID))) {
            try await store.setLink(profileID: taxes.profileID, to: work.profileID)
        }
        await #expect(throws: SettingsStoreError.linkRefused(.profileIsLinkedTo(personal.profileID))) {
            try await store.setLink(profileID: personal.profileID, to: taxes.profileID)
        }
        await #expect(throws: SettingsStoreError.linkRefused(.selfLink)) {
            try await store.setLink(profileID: taxes.profileID, to: taxes.profileID)
        }
        await #expect(throws: SettingsStoreError.linkRefused(.sourceNotFound(unknown))) {
            try await store.setLink(profileID: taxes.profileID, to: unknown)
        }
        await #expect(throws: SettingsStoreError.profileNotFound(unknown)) {
            try await store.setLink(profileID: unknown, to: personal.profileID)
        }
        await #expect(throws: SettingsStoreError.linkRefused(.sourceHasLink(work.profileID))) {
            try await store.addProfile(Self.draft("Home", linkedTo: work.profileID))
        }

        #expect(try Data(contentsOf: container.settingsFile) == before)
        #expect(await store.profiles.map(\.name) == ["Personal", "Work", "Taxes"])
        #expect(await store.profiles.map(\.linkedProfileID) == [nil, personal.profileID, nil])
    }

    @Test func storedBadLinksAreTurnedOffAndSaved() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let ids = (0..<7).map { _ in UUID() }
        let missing = UUID()
        // 0 links to a missing profile. 2 links to 1, which is valid. 3 links to 2, a linked profile.
        // 4 and 5 make a loop of two. 6 links to itself.
        let stored = [
            Self.storedProfile(id: ids[0], name: "Missing", link: missing, marker: 10),
            Self.storedProfile(id: ids[1], name: "Personal", link: nil, marker: 11),
            Self.storedProfile(id: ids[2], name: "Work", link: ids[1], marker: 12),
            Self.storedProfile(id: ids[3], name: "Chain", link: ids[2], marker: 13),
            Self.storedProfile(id: ids[4], name: "LoopA", link: ids[5], marker: 14),
            Self.storedProfile(id: ids[5], name: "LoopB", link: ids[4], marker: 15),
            Self.storedProfile(id: ids[6], name: "Self", link: ids[6], marker: 16),
        ]
        try Self.writeStored(stored, to: container)

        // Before the repair, a bad link gives the own settings.
        #expect(ProfileLinks.effectiveSettings(of: stored[0], in: stored) == stored[0].ownSettings)
        #expect(ProfileLinks.effectiveSettings(of: stored[3], in: stored) == stored[3].ownSettings)
        #expect(ProfileLinks.effectiveSettings(of: stored[4], in: stored) == stored[4].ownSettings)
        #expect(ProfileLinks.effectiveSettings(of: stored[2], in: stored) == stored[1].ownSettings)

        let store = SettingsStore(containerURL: container.url)
        let turnedOff = try await store.repairLinks()

        #expect(
            turnedOff == [
                TurnedOffLink(profileID: ids[0], sourceID: missing, reason: .missingSource),
                TurnedOffLink(profileID: ids[3], sourceID: ids[2], reason: .linkedSource),
                TurnedOffLink(profileID: ids[4], sourceID: ids[5], reason: .loop),
                TurnedOffLink(profileID: ids[5], sourceID: ids[4], reason: .loop),
                TurnedOffLink(profileID: ids[6], sourceID: ids[6], reason: .loop),
            ]
        )

        let expectedLinks: [UUID?] = [nil, nil, ids[1], nil, nil, nil, nil]
        let fromReader = try SettingsReader(containerURL: container.url).profiles()
        #expect(fromReader.map(\.linkedProfileID) == expectedLinks)
        #expect(await store.profiles.map(\.linkedProfileID) == expectedLinks)
        #expect(fromReader.map(\.ownSettings) == stored.map(\.ownSettings))

        // A second repair finds nothing and does not write.
        let after = try Data(contentsOf: container.settingsFile)
        #expect(try await store.repairLinks() == [])
        #expect(try Data(contentsOf: container.settingsFile) == after)
    }

    // MARK: - Properties

    @Test func repairLeavesOnlyValidLinks() {
        var generator = SeededGenerator(seed: 0xC1E7_0006)
        for _ in 0..<300 {
            let stored = Self.randomGraph(using: &generator)
            let (repaired, turnedOff) = ProfileLinks.repair(stored)
            let byID = Dictionary(uniqueKeysWithValues: repaired.map { ($0.profileID, $0) })

            #expect(repaired.map(\.profileID) == stored.map(\.profileID))
            for (old, new) in zip(stored, repaired) {
                // Rule 1: each link that stays names another profile that has no link.
                if let source = new.linkedProfileID {
                    #expect(source != new.profileID)
                    #expect(byID[source]?.linkedProfileID == nil)
                }
                // Rule 2: a valid stored link stays. A bad one is off, and listed one time with its reason.
                let reason = Self.expectedReason(for: old, in: stored)
                #expect(new.linkedProfileID == (reason == nil ? old.linkedProfileID : nil))
                let records = turnedOff.filter { $0.profileID == old.profileID }
                if let reason, let source = old.linkedProfileID {
                    #expect(records == [TurnedOffLink(profileID: old.profileID, sourceID: source, reason: reason)])
                } else {
                    #expect(records.isEmpty)
                }
                // Rule 3: the repair changes only the link.
                var linkRestored = new
                linkRestored.linkedProfileID = old.linkedProfileID
                #expect(linkRestored == old)
            }
            // Rule 4: a second repair changes nothing.
            #expect(ProfileLinks.repair(repaired).turnedOff.isEmpty)
            #expect(ProfileLinks.repair(repaired).profiles == repaired)
        }
    }

    @Test func checkLinkAndEffectiveSettingsFollowTheRules() {
        var generator = SeededGenerator(seed: 0xC1E7_0016)
        for _ in 0..<200 {
            let profiles = Self.randomValidGraph(using: &generator)
            let byID = Dictionary(uniqueKeysWithValues: profiles.map { ($0.profileID, $0) })
            let candidates = profiles.map(\.profileID) + [UUID()]

            for profile in profiles {
                // Rule 5: a linked profile uses the own settings of its source. Others use their own.
                let expected = profile.linkedProfileID.flatMap { byID[$0]?.ownSettings } ?? profile.ownSettings
                #expect(ProfileLinks.effectiveSettings(of: profile, in: profiles) == expected)

                // Rule 6: each new link is refused for the first rule that it breaks, and accepted otherwise.
                for source in candidates {
                    let expectedError = Self.expectedLinkError(from: profile.profileID, to: source, in: profiles)
                    var actual: LinkError?
                    do throws(LinkError) {
                        try ProfileLinks.checkLink(profileID: profile.profileID, to: source, in: profiles)
                    } catch {
                        actual = error
                    }
                    #expect(actual == expectedError)
                }
            }
        }
    }
}

// MARK: - Generators and expected results

extension LinkedSettingsTests {

    // Make 1 to 8 profiles. Each link is none, a random profile (also itself), or an unknown ID.
    static func randomGraph(using generator: inout SeededGenerator) -> [Profile] {
        let count = Int.random(in: 1...8, using: &generator)
        let ids = (0..<count).map { _ in UUID() }
        return ids.enumerated().map { index, id in
            let link: UUID?
            switch Int.random(in: 0..<4, using: &generator) {
            case 0: link = nil
            case 1: link = UUID()
            default: link = ids.randomElement(using: &generator)
            }
            return storedProfile(id: id, name: "P\(index)", link: link, marker: index + 1)
        }
    }

    // Make 1 to 8 profiles with valid links only: each source is a profile with no link.
    static func randomValidGraph(using generator: inout SeededGenerator) -> [Profile] {
        let count = Int.random(in: 1...8, using: &generator)
        let ids = (0..<count).map { _ in UUID() }
        let sourceCount = Int.random(in: 1...count, using: &generator)
        let sources = Array(ids.prefix(sourceCount))
        return ids.enumerated().map { index, id in
            let isSource = index < sourceCount
            let link = isSource || Bool.random(using: &generator) ? nil : sources.randomElement(using: &generator)
            return storedProfile(id: id, name: "P\(index)", link: link, marker: index + 1)
        }
    }

    // The reason that a stored link is bad, from the stored data before the repair, or nil when it is valid.
    static func expectedReason(for profile: Profile, in profiles: [Profile]) -> InvalidLinkReason? {
        guard let source = profile.linkedProfileID else {
            return nil
        }
        let byID = Dictionary(uniqueKeysWithValues: profiles.map { ($0.profileID, $0) })
        var current: UUID? = source
        for _ in 0...profiles.count {
            guard let step = current else {
                break
            }
            if step == profile.profileID {
                return .loop
            }
            current = byID[step]?.linkedProfileID
        }
        guard let sourceProfile = byID[source] else {
            return .missingSource
        }
        return sourceProfile.linkedProfileID == nil ? nil : .linkedSource
    }

    // The error of a new link, checked in this order: self, missing source, source with a link, linked-to profile.
    static func expectedLinkError(from profileID: UUID, to source: UUID, in profiles: [Profile]) -> LinkError? {
        if profileID == source {
            return .selfLink
        }
        guard let sourceProfile = profiles.first(where: { $0.profileID == source }) else {
            return .sourceNotFound(source)
        }
        if sourceProfile.linkedProfileID != nil {
            return .sourceHasLink(source)
        }
        if profiles.contains(where: { $0.linkedProfileID == profileID }) {
            return .profileIsLinkedTo(profileID)
        }
        return nil
    }
}
