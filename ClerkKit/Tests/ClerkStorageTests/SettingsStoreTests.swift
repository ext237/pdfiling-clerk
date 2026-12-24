// needs: swift
// run: swift test --package-path ClerkKit --filter SettingsStoreTests
//
// Acceptance tests of CLERK-001-T02. Protected: the developer does not change this file.
// Covers CLERK-001-R02, CLERK-001-R17, CLERK-001-R28, CLERK-001-R31, CLERK-001-S06.
// Automates CLERK-001-Q14 step 2.

import ClerkModel
import ClerkStorage
import Foundation
import Testing

@Suite struct SettingsStoreTests {

    static let starterNames = [
        "Banks", "Checks", "Credit Cards", "Loans", "Taxes", "Investments and Retirement", "Insurance", "Housing",
        "Electricity", "Gas", "Water", "Internet and Phone", "Medical and Dental", "Vehicles",
        "Employment and Benefits", "Education", "Donations", "Travel", "Receipts and Warranties",
        "Legal and Personal Records",
    ]

    static func personalDraft() -> ProfileDraft {
        ProfileDraft(
            name: " Personal ",
            ingestFolder: FolderRef(bookmark: Data([1, 2, 3]), path: "/Users/test/PDFs", access: .ready),
            archiveRoot: FolderRef(bookmark: Data([4, 5]), path: "/Users/test/PDFs", access: .ready),
            linkedProfileID: nil
        )
    }

    // MARK: - Examples

    @Test func newProfileGetsDefaultsAndStarterCategories() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let store = SettingsStore(containerURL: container.url)

        let profile = try await store.addProfile(Self.personalDraft())

        #expect(profile.name == "Personal")
        #expect(profile.enabled == true)
        #expect(profile.linkedProfileID == nil)
        #expect(profile.ingestFolder == Data([1, 2, 3]))
        #expect(profile.ingestFolderPath == "/Users/test/PDFs")
        #expect(profile.archiveRoot == Data([4, 5]))
        #expect(profile.archiveAccess == .ready)

        let settings = profile.ownSettings
        #expect(settings.text == TextSettings(ocrPageLimit: 25, firstPages: 3, readableThreshold: 120))
        #expect(settings.mode == .offline)
        #expect(settings.ollamaAddress == "http://localhost:11434")
        #expect(settings.watchInBackground == false)

        #expect(FilingCategory.starterCategoryNames == Self.starterNames)
        #expect(settings.categories.map(\.name) == Self.starterNames)
        for category in settings.categories {
            #expect(category.checked == true)
            #expect(category.removed == false)
            #expect(category.source == .starter)
            #expect(category.profileID == profile.profileID)
        }

        // The JSON keys at each level of settings.json.
        let data = try Data(contentsOf: container.settingsFile)
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(root.keys) == ["profiles", "schema_version"])
        #expect(root["schema_version"] as? Int == 1)

        let profiles = try #require(root["profiles"] as? [[String: Any]])
        let stored = try #require(profiles.first)
        #expect(
            Set(stored.keys) == [
                "archive_access", "archive_root", "archive_root_path", "enabled", "ingest_access",
                "ingest_folder", "ingest_folder_path", "name", "own_settings", "profile_id",
            ]
        )
        #expect(stored["ingest_folder"] as? String == "AQID")
        #expect(stored["ingest_access"] as? String == "ready")
        #expect(stored["archive_root_path"] as? String == "/Users/test/PDFs")

        let own = try #require(stored["own_settings"] as? [String: Any])
        #expect(Set(own.keys) == ["categories", "mode", "ollama_address", "text", "watch_in_background"])
        #expect(own["mode"] as? String == "offline")

        let text = try #require(own["text"] as? [String: Any])
        #expect(Set(text.keys) == ["first_pages", "ocr_page_limit", "readable_threshold"])

        let categories = try #require(own["categories"] as? [[String: Any]])
        let first = try #require(categories.first)
        #expect(Set(first.keys) == ["checked", "id", "name", "profile_id", "removed", "source"])
        #expect(first["source"] as? String == "starter")
    }

    @Test func missingValuesAreNamedAndNothingIsSaved() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let store = SettingsStore(containerURL: container.url)

        let draft = ProfileDraft(name: "  ", ingestFolder: nil, archiveRoot: nil, linkedProfileID: nil)
        await #expect(throws: SettingsStoreError.missingFields([.name, .ingestFolder, .archiveRoot])) {
            try await store.addProfile(draft)
        }
        #expect(await store.profiles.isEmpty)
        #expect(FileManager.default.fileExists(atPath: container.settingsFile.path) == false)
    }

    // MARK: - Property

    @Test func readerGetsTheSavedProfilesAndNeverWrites() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let store = SettingsStore(containerURL: container.url)
        var generator = SeededGenerator(seed: 0xC1E7_0002)
        let letters = Array("abcdefghijklmnopqrstuvwxyzé ")

        for index in 0..<30 {
            // The index prefix keeps each name unique, ignoring case.
            let prefix = "P\(index)-"
            let extra = Int.random(in: 0...(40 - prefix.count - 1), using: &generator)
            let tail = String((0..<extra).map { _ in letters.randomElement(using: &generator) ?? "a" })
            let name = prefix + tail + "x"
            let bytes = (0..<Int.random(in: 0...64, using: &generator)).map { _ in
                UInt8.random(in: 0...255, using: &generator)
            }
            let draft = ProfileDraft(
                name: name,
                ingestFolder: FolderRef(bookmark: Data(bytes), path: "/Volumes/Test/In \(index)", access: .ready),
                archiveRoot: FolderRef(
                    bookmark: Data(bytes.reversed()),
                    path: "/Volumes/Test/Out \(index)",
                    access: .needsFolderAccess
                ),
                linkedProfileID: nil
            )
            _ = try await store.addProfile(draft)
        }

        let saved = await store.profiles
        #expect(saved.count == 30)

        let path = container.settingsFile.path
        let bytesBefore = try Data(contentsOf: container.settingsFile)
        let dateBefore = try FileManager.default.attributesOfItem(atPath: path)[.modificationDate] as? Date

        let reader = SettingsReader(containerURL: container.url)
        for _ in 0..<3 {
            #expect(try reader.profiles() == saved)
        }

        let attributes = try FileManager.default.attributesOfItem(atPath: path)
        #expect(try Data(contentsOf: container.settingsFile) == bytesBefore)
        #expect(attributes[.modificationDate] as? Date == dateBefore)
        #expect((attributes[.posixPermissions] as? NSNumber)?.intValue == 0o600)
    }

    // MARK: - Errors

    @Test func failedWriteKeepsTheLastSavedProfiles() async throws {
        let container = try TemporaryContainer()
        defer { container.remove() }
        let store = SettingsStore(containerURL: container.url)
        let profile = try await store.addProfile(Self.personalDraft())

        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: container.url.path)
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: container.url.path)
        }

        await #expect(throws: SettingsStoreError.writeFailed(path: container.settingsFile.path)) {
            try await store.renameProfile(id: profile.profileID, to: "Home")
        }
        #expect(await store.profiles.map(\.name) == ["Personal"])
        #expect(try SettingsReader(containerURL: container.url).profiles().map(\.name) == ["Personal"])
    }
}

// MARK: - Test support

/// A new, empty folder that acts as the App Group container.
struct TemporaryContainer {
    let url: URL

    var settingsFile: URL {
        url.appendingPathComponent("settings.json")
    }

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClerkStorageTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    func remove() {
        try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
        try? FileManager.default.removeItem(at: url)
    }
}

/// SplitMix64. A fixed seed gives the same drafts on each run.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}
