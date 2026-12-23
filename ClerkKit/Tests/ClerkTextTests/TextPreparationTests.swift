// needs: swift
// run: swift test --package-path ClerkKit --filter TextPreparationTests
//
// Acceptance tests of CLERK-002-T06. Protected: the developer does not change this file.
// Covers CLERK-002-R08, CLERK-002-R09, CLERK-002-R25. Automates CLERK-002-S02 (3 PDF types).
// The test PDFs are made at run time in a new temporary folder for each test, with the helpers of
// TextExtractorTests and PageTriageTests. All tests use a fake recognizer.

import ClerkText
import CryptoKit
import Foundation
import Testing

@Suite struct TextPreparationTests {

    // A text PDF gives `textReady` with every page, and the sample pages of `TextSample`.
    @Test func textReadyHoldsPageTextsAndSample() async throws {
        let folder = try TestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent("four.pdf")
        try TriagePdf.write(
            to: url,
            pages: [
                TriagePage(text: "Page one 2026"),
                TriagePage(text: "Page two 2026"),
                TriagePage(text: "Page three 2026"),
                TriagePage(text: "Page four 2026"),
            ])
        let preparation = TextPreparation(triage: PageTriage(recognizer: FakeRecognizer(texts: [])))

        let result = await preparation.prepare(fileAt: url, ocrPageLimit: 25, firstPages: 1)

        guard case .textReady(let pages, let sample) = result else {
            Issue.record("Expected textReady, got \(result)")
            return
        }
        #expect(pages.map(\.pageNumber) == [1, 2, 3, 4])
        #expect(sample.map(\.pageNumber) == [1, 4])
        #expect(sample[0] == pages[0])
        #expect(sample[1] == pages[3])
        #expect(sample[1].text?.contains("Page four") == true)
    }

    // The other results of the page triage pass through unchanged.
    @Test func otherOutcomesPassThrough() async throws {
        let folder = try TestFolder()
        defer { folder.remove() }
        let damaged = folder.url.appendingPathComponent("damaged.pdf")
        try Data("%PDF-1.7\nnot a pdf".utf8).write(to: damaged)
        let scanned = folder.url.appendingPathComponent("scanned.pdf")
        try TriagePdf.write(to: scanned, pages: [TriagePage(scannedText: "INVOICE 2026")])
        let preparation = TextPreparation(triage: PageTriage(recognizer: FakeRecognizer(texts: ["INVOICE 2026"])))

        #expect(await preparation.prepare(fileAt: damaged, ocrPageLimit: 25, firstPages: 3) == .unreadable)
        #expect(await preparation.prepare(fileAt: scanned, ocrPageLimit: 0, firstPages: 3) == .tooManyOcrPages)
    }

    // The bytes of each PDF, and the files of its folder, are the same after each outcome.
    @Test func originalBytesAndFolderStayTheSame() async throws {
        let folder = try TestFolder()
        defer { folder.remove() }
        let text = folder.url.appendingPathComponent("text.pdf")
        try TriagePdf.write(to: text, pages: [TriagePage(text: "Statement 2026")])
        let scanned = folder.url.appendingPathComponent("scanned.pdf")
        try TriagePdf.write(to: scanned, pages: [TriagePage(scannedText: "RECEIPT 2026")])
        let damaged = folder.url.appendingPathComponent("damaged.pdf")
        try Data("%PDF-1.7\nbroken".utf8).write(to: damaged)
        let urls = [text, scanned, damaged]
        let hashesBefore = try urls.map(Self.sha256)
        let filesBefore = try Self.fileNames(in: folder.url)
        let preparation = TextPreparation(
            triage: PageTriage(recognizer: FakeRecognizer(texts: ["RECEIPT 2026", "RECEIPT 2026"])))

        for url in urls {
            _ = await preparation.prepare(fileAt: url, ocrPageLimit: 25, firstPages: 3)
        }

        #expect(try urls.map(Self.sha256) == hashesBefore)
        #expect(try Self.fileNames(in: folder.url) == filesBefore)
    }

    private static func sha256(_ url: URL) throws -> String {
        let digest = SHA256.hash(data: try Data(contentsOf: url))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private static func fileNames(in folder: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }
}
