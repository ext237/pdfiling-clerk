// needs: swift
// run: swift test --package-path ClerkKit --filter IndexRefreshTests
//
// Acceptance tests of CLERK-005-T03. Protected: the developer does not change this file.
// Covers CLERK-005-R02, R04, R05, R22, R23, R24.

import ClerkIndex
import CoreGraphics
import Foundation
import PDFKit
import Testing

@Suite struct IndexRefreshTests {

    private struct Setup {
        let folder: IndexTestFolder
        let root: URL
        let index: ArchiveIndex
        let profile = UUID()

        init() throws {
            folder = try IndexTestFolder()
            root = folder.url.appendingPathComponent("Archive")
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            index = try ArchiveIndex(url: folder.url.appendingPathComponent(ArchiveIndex.fileName))
        }

        @discardableResult
        func pdf(_ path: String, pages: Int = 1, mark: String = "") throws -> URL {
            let url = root.appendingPathComponent(path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try IndexTestPdf.write(to: url, pages: pages, mark: mark)
            return url
        }

        func refresh() throws -> RefreshSummary? {
            try IndexRefresh.refresh(index, profileID: profile, archiveRoot: root, skipping: [root.appendingPathComponent("In")])
        }

        func paths() throws -> [String] {
            try index.entries(profileID: profile).map(\.archivePath).sorted()
        }
    }

    @Test func pdfsInCategoryFoldersAreFoundAndOthersAreNot() throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        try setup.pdf("Banks/a.pdf")
        try setup.pdf("Banks/2021/b.PDF")
        try setup.pdf("Taxes/c.pdf")
        try setup.pdf("loose.pdf")
        try setup.pdf("Banks/.hidden.pdf")
        try setup.pdf("Banks/.clerk-staging-1.pdf")
        try setup.pdf(".Hidden/d.pdf")
        try setup.pdf("needs-review/e.pdf")
        try setup.pdf("In/f.pdf")
        try Data("x".utf8).write(to: setup.root.appendingPathComponent("Banks/notes.txt"))

        let found = IndexRefresh.pdfsOnDisk(archiveRoot: setup.root, skipping: [setup.root.appendingPathComponent("In")])

        #expect(found.map { $0.keys.sorted() } == ["Banks/2021/b.PDF", "Banks/a.pdf", "Taxes/c.pdf"])
        #expect(found?["Banks/a.pdf"]?.lastPathComponent == "a.pdf")
        #expect(IndexRefresh.pdfsOnDisk(archiveRoot: setup.root.appendingPathComponent("Missing")) == nil)
    }

    @Test func aFirstRefreshAddsEachPdfWithItsFacts() throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        let url = try setup.pdf("Banks/a.pdf", pages: 3)
        try setup.pdf("Taxes/b.pdf")
        try setup.pdf("In/c.pdf")

        let summary = try setup.refresh()

        #expect(summary == RefreshSummary(added: 2))
        let entry = try setup.index.entry(profileID: setup.profile, path: "Banks/a.pdf")
        #expect(entry?.pageCount == 3)
        #expect(entry?.currentFingerprint == PDFFacts.sha256(of: url))
        #expect(entry?.byteSize == Int64(try Data(contentsOf: url).count))
        #expect(entry?.textRead == false)
        #expect(entry?.tagsWritten == false)
        #expect(try setup.paths() == ["Banks/a.pdf", "Taxes/b.pdf"])
        #expect(try setup.refresh() == RefreshSummary())
    }

    @Test func appDataAndKeywordsInAPdfFillTheEntry() throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        let url = try setup.pdf("Banks/a.pdf")
        let data = ClerkAppData(
            originalFingerprint: "abc", originalByteSize: 42,
            filingData: FilingData(originalFilename: "scan.pdf", entity: "Citizens Bank", category: "Banks"))
        try IndexTestPdf.setAttributes(of: url, keywords: "bank; 2021, statement", appData: data)

        _ = try setup.refresh()

        let entry = try setup.index.entry(profileID: setup.profile, path: "Banks/a.pdf")
        #expect(entry?.keywords == ["bank", "2021", "statement"])
        #expect(entry?.originalFingerprint == "abc")
        #expect(entry?.originalByteSize == 42)
        #expect(entry?.filingData == data.filingData)
        #expect(entry?.tagsWritten == true)
    }

    @Test func aMovedPdfKeepsItsEntryAndADeletedPdfLosesIt() throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        let moved = try setup.pdf("Banks/a.pdf", mark: "a")
        let deleted = try setup.pdf("Banks/b.pdf", mark: "b")
        _ = try setup.refresh()
        var withData = try #require(try setup.index.entry(profileID: setup.profile, path: "Banks/a.pdf"))
        withData.filingData = FilingData(entity: "Kept")
        try setup.index.upsert(withData)
        try setup.index.setPageTexts(["text"], profileID: setup.profile, path: "Banks/a.pdf")

        try FileManager.default.createDirectory(at: setup.root.appendingPathComponent("Taxes"), withIntermediateDirectories: true)
        try FileManager.default.moveItem(at: moved, to: setup.root.appendingPathComponent("Taxes/a.pdf"))
        try FileManager.default.removeItem(at: deleted)
        try setup.index.setPageTexts(["gone"], profileID: setup.profile, path: "Banks/b.pdf")

        let summary = try setup.refresh()

        #expect(summary == RefreshSummary(moved: 1, removed: 1))
        #expect(try setup.paths() == ["Taxes/a.pdf"])
        let entry = try setup.index.entry(profileID: setup.profile, path: "Taxes/a.pdf")
        #expect(entry?.filingData == FilingData(entity: "Kept"))
        #expect(try setup.index.pageTexts(profileID: setup.profile, path: "Taxes/a.pdf") == ["text"])
        #expect(try setup.index.pageTexts(profileID: setup.profile, path: "Banks/b.pdf") == [])
    }

    @Test func aChangedPdfIsReadAgainAndKeepsItsFilingData() throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        let url = try setup.pdf("Banks/a.pdf", pages: 1)
        _ = try setup.refresh()
        var withData = try #require(try setup.index.entry(profileID: setup.profile, path: "Banks/a.pdf"))
        withData.filingData = FilingData(entity: "Kept")
        try setup.index.upsert(withData)
        try setup.index.setPageTexts(["old"], profileID: setup.profile, path: "Banks/a.pdf")

        try IndexTestPdf.write(to: url, pages: 2, mark: "changed")
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: 60)], ofItemAtPath: url.path)

        let summary = try setup.refresh()

        #expect(summary == RefreshSummary(changed: 1))
        let entry = try setup.index.entry(profileID: setup.profile, path: "Banks/a.pdf")
        #expect(entry?.pageCount == 2)
        #expect(entry?.currentFingerprint == PDFFacts.sha256(of: url))
        #expect(entry?.filingData == FilingData(entity: "Kept"))
        #expect(entry?.textRead == false)
        #expect(try setup.index.pageTexts(profileID: setup.profile, path: "Banks/a.pdf") == [])
    }

    @Test func aMissingArchiveRootKeepsEachEntry() throws {
        let setup = try Setup()
        defer { setup.folder.remove() }
        try setup.pdf("Banks/a.pdf")
        _ = try setup.refresh()

        let missing = try IndexRefresh.refresh(
            setup.index, profileID: setup.profile, archiveRoot: setup.folder.url.appendingPathComponent("Unplugged"))

        #expect(missing == nil)
        #expect(try setup.paths() == ["Banks/a.pdf"])
    }
}

/// Writes small test PDFs.
enum IndexTestPdf {
    /// Writes a PDF with `pages` empty pages. `mark` goes into the title, so two PDFs differ.
    static func write(to url: URL, pages: Int, mark: String = "") throws {
        var box = CGRect(x: 0, y: 0, width: 200, height: 200)
        let info = [kCGPDFContextTitle as String: "Test \(mark)"] as CFDictionary
        guard let context = CGContext(url as CFURL, mediaBox: &box, info) else {
            throw CocoaError(.fileWriteUnknown)
        }
        for _ in 0..<pages {
            context.beginPDFPage(nil)
            context.endPDFPage()
        }
        context.closePDF()
    }

    /// Sets the keywords and the app data of the PDF at `url`.
    static func setAttributes(of url: URL, keywords: String, appData: ClerkAppData) throws {
        guard let document = PDFDocument(url: url) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        var attributes = document.documentAttributes ?? [:]
        attributes[PDFDocumentAttribute.keywordsAttribute] = keywords
        attributes[PDFFacts.appDataKey] = String(decoding: try JSONEncoder().encode(appData), as: UTF8.self)
        document.documentAttributes = attributes
        guard document.write(to: url) else {
            throw CocoaError(.fileWriteUnknown)
        }
    }
}
