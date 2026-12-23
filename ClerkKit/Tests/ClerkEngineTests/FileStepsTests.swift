// needs: swift
// run: swift test --package-path ClerkKit --filter FileStepsTests
//
// Acceptance tests of CLERK-004-T08-SUB1. Protected: the developer does not change this file.
// Covers CLERK-004-R18, CLERK-004-R22. Each test makes its files in a new temporary folder.

import ClerkEngine
import CoreGraphics
import Foundation
import Testing

@Suite struct FileStepsTests {

    @Test func fingerprintAndPageCount() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let text = folder.url.appendingPathComponent("abc.txt")
        try Data("abc".utf8).write(to: text)
        let pdf = folder.url.appendingPathComponent("three.pdf")
        try EngineTestPdf.write(to: pdf, pages: 3)

        #expect(FileSteps.sha256(of: text) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        #expect(FileSteps.sha256(of: folder.url.appendingPathComponent("missing.pdf")) == nil)
        #expect(FileSteps.pageCount(of: pdf) == 3)
        #expect(FileSteps.pageCount(of: text) == nil)
    }

    @Test func publishNeverOverwrites() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let existing = folder.url.appendingPathComponent("a.pdf")
        try Data("old".utf8).write(to: existing)
        let staged = folder.url.appendingPathComponent(".staged.pdf")
        try Data("new".utf8).write(to: staged)

        let published = try FileSteps.publish(staged, in: folder.url) { $0 == 1 ? "a.pdf" : "a (\($0)).pdf" }

        #expect(published.lastPathComponent == "a (2).pdf")
        #expect(try Data(contentsOf: existing) == Data("old".utf8))
        #expect(try Data(contentsOf: published) == Data("new".utf8))
        #expect(!FileManager.default.fileExists(atPath: staged.path))

        let second = folder.url.appendingPathComponent(".second.pdf")
        try Data("x".utf8).write(to: second)
        #expect(throws: FileStepError.self) {
            try FileSteps.publish(second, in: folder.url) { $0 == 1 ? "a.pdf" : nil }
        }
        #expect(FileManager.default.fileExists(atPath: second.path))
    }

    @Test func syncToDiskWorksForFilesAndFolders() throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let file = folder.url.appendingPathComponent("a.pdf")
        try Data("a".utf8).write(to: file)

        try FileSteps.syncToDisk(file)
        try FileSteps.syncToDisk(folder.url)
        #expect(throws: FileStepError.self) {
            try FileSteps.syncToDisk(folder.url.appendingPathComponent("missing.pdf"))
        }
    }
}

/// A new temporary folder for one test.
struct EngineTestFolder {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClerkEngineTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    func remove() {
        try? FileManager.default.removeItem(at: url)
    }
}

/// Writes small test PDFs with Core Graphics.
enum EngineTestPdf {
    struct WriteError: Error {}

    static func write(to url: URL, pages: Int) throws {
        var box = CGRect(x: 0, y: 0, width: 612, height: 792)
        guard let context = CGContext(url as CFURL, mediaBox: &box, nil) else {
            throw WriteError()
        }
        for _ in 0..<pages {
            context.beginPDFPage(nil)
            context.fill(CGRect(x: 72, y: 72, width: 100, height: 20))
            context.endPDFPage()
        }
        context.closePDF()
    }
}
