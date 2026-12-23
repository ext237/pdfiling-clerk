// needs: swift
// run: swift test --package-path ClerkKit --filter ArchiveIndexTests
//
// Acceptance tests of CLERK-005-T02. Protected: the developer does not change this file.
// Covers CLERK-005-R01, R05, R07, R18, R23.

import ClerkIndex
import Foundation
import Testing

@Suite struct ArchiveIndexTests {

    private static func sample(_ profile: UUID, _ path: String, size: Int64 = 100, fingerprint: String = "aa") -> IndexEntry {
        IndexEntry(
            profileID: profile, archivePath: path, byteSize: size, modifiedAt: 1_700_000_000.25,
            currentFingerprint: fingerprint, originalFingerprint: "bb", originalByteSize: 90, pageCount: 2,
            keywords: ["bank", "2021"], tagsWritten: true,
            filingData: FilingData(originalFilename: "scan.pdf", entity: "Citizens Bank", category: "Banks"))
    }

    @Test func anEntryIsStoredAndReadBackWithEachField() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let index = try ArchiveIndex(url: folder.url.appendingPathComponent(ArchiveIndex.fileName))
        let profile = UUID()
        let entry = Self.sample(profile, "Banks/a.pdf")

        try index.upsert(entry)

        #expect(index.wasCreated)
        #expect(try index.entry(profileID: profile, path: "Banks/a.pdf") == entry)
        #expect(try index.entry(profileID: UUID(), path: "Banks/a.pdf") == nil)
        let bare = IndexEntry(profileID: profile, archivePath: "b.pdf", byteSize: 1, modifiedAt: 0, currentFingerprint: "cc", pageCount: 0)
        try index.upsert(bare)
        #expect(try index.entry(profileID: profile, path: "b.pdf") == bare)
    }

    @Test func upsertReplacesTheEntryAtTheSamePath() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let index = try ArchiveIndex(url: folder.url.appendingPathComponent(ArchiveIndex.fileName))
        let profile = UUID()
        try index.upsert(Self.sample(profile, "Banks/a.pdf"))
        try index.setPageTexts(["page one"], profileID: profile, path: "Banks/a.pdf")

        var changed = Self.sample(profile, "Banks/a.pdf", size: 200, fingerprint: "dd")
        changed.keywords = []
        try index.upsert(changed)

        let stored = try index.entry(profileID: profile, path: "Banks/a.pdf")
        #expect(stored?.byteSize == 200)
        #expect(stored?.currentFingerprint == "dd")
        #expect(stored?.keywords == [])
        #expect(stored?.textRead == true)
        #expect(try index.pageTexts(profileID: profile, path: "Banks/a.pdf") == ["page one"])
        #expect(try index.entries(profileID: profile).count == 1)
    }

    @Test func entriesAreListedByProfileAndBySize() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let index = try ArchiveIndex(url: folder.url.appendingPathComponent(ArchiveIndex.fileName))
        let profile = UUID()
        let other = UUID()
        try index.upsert(Self.sample(profile, "Banks/first.pdf", size: 100))
        try index.upsert(Self.sample(profile, "Banks/second.pdf", size: 300))
        try index.upsert(Self.sample(profile, "Taxes/third.pdf", size: 100))
        try index.upsert(Self.sample(other, "Banks/first.pdf", size: 100))

        #expect(try index.entries(profileID: profile).map(\.archivePath) == ["Banks/first.pdf", "Banks/second.pdf", "Taxes/third.pdf"])
        #expect(try index.entries(profileID: profile, byteSize: 100).map(\.archivePath) == ["Banks/first.pdf", "Taxes/third.pdf"])
        // 90 is the original byte size of each sample.
        #expect(try index.entries(profileID: profile, byteSize: 90).count == 3)
        #expect(try index.entries(profileID: profile, byteSize: 5).isEmpty)
        #expect(try index.entries(profileID: other).count == 1)
    }

    @Test func pageTextsAreSetReadAndCleared() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let index = try ArchiveIndex(url: folder.url.appendingPathComponent(ArchiveIndex.fileName))
        let profile = UUID()
        try index.upsert(Self.sample(profile, "Banks/a.pdf"))
        try index.upsert(Self.sample(profile, "Banks/b.pdf"))
        #expect(try index.entriesWithoutText(profileID: profile).count == 2)

        try index.setPageTexts(["one", "", "three"], profileID: profile, path: "Banks/a.pdf")
        #expect(try index.pageTexts(profileID: profile, path: "Banks/a.pdf") == ["one", "", "three"])
        #expect(try index.entriesWithoutText(profileID: profile).map(\.archivePath) == ["Banks/b.pdf"])

        try index.setPageTexts(["new"], profileID: profile, path: "Banks/a.pdf")
        #expect(try index.pageTexts(profileID: profile, path: "Banks/a.pdf") == ["new"])

        try index.setPageTexts(nil, profileID: profile, path: "Banks/a.pdf")
        #expect(try index.pageTexts(profileID: profile, path: "Banks/a.pdf") == [])
        #expect(try index.entry(profileID: profile, path: "Banks/a.pdf")?.textRead == false)
    }

    @Test func moveKeepsTheDataAndRemoveDropsTheText() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let index = try ArchiveIndex(url: folder.url.appendingPathComponent(ArchiveIndex.fileName))
        let profile = UUID()
        try index.upsert(Self.sample(profile, "Banks/a.pdf"))
        try index.setPageTexts(["kept"], profileID: profile, path: "Banks/a.pdf")

        try index.move(profileID: profile, from: "Banks/a.pdf", to: "Taxes/a.pdf")

        #expect(try index.entry(profileID: profile, path: "Banks/a.pdf") == nil)
        var expected = Self.sample(profile, "Taxes/a.pdf")
        expected.textRead = true
        #expect(try index.entry(profileID: profile, path: "Taxes/a.pdf") == expected)
        #expect(try index.pageTexts(profileID: profile, path: "Taxes/a.pdf") == ["kept"])

        try index.remove(profileID: profile, path: "Taxes/a.pdf")
        #expect(try index.entries(profileID: profile).isEmpty)
        try index.upsert(Self.sample(profile, "Taxes/a.pdf"))
        #expect(try index.pageTexts(profileID: profile, path: "Taxes/a.pdf") == [])
    }

    @Test func theIndexSurvivesReopeningAndADamagedFileIsMadeNew() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent(ArchiveIndex.fileName)
        let profile = UUID()
        do {
            let index = try ArchiveIndex(url: url)
            try index.upsert(Self.sample(profile, "Banks/a.pdf"))
        }

        let reopened = try ArchiveIndex(url: url)
        #expect(!reopened.wasCreated)
        #expect(try reopened.entries(profileID: profile).count == 1)

        try Data(repeating: 0x41, count: 4096).write(to: url)
        let rebuilt = try ArchiveIndex(url: url)
        #expect(rebuilt.wasCreated)
        #expect(try rebuilt.entries(profileID: profile).isEmpty)
        try rebuilt.upsert(Self.sample(profile, "Banks/a.pdf"))
        #expect(try rebuilt.entries(profileID: profile).count == 1)
    }
}
