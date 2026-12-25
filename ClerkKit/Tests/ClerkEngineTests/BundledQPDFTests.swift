// needs: swift
// run: swift test --package-path ClerkKit --filter BundledQPDFTests
//
// CLERK-014-T01: the bundled qpdf. Covers CLERK-014-R06 and the time limit of R14.

import ClerkEngine
import Foundation
import PDFKit
import Testing

@Suite struct BundledQPDFTests {

    /// Vendor/qpdf/qpdf of this repository.
    private static let vendored = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Vendor/qpdf/qpdf")

    @Test func theLosslessRewriteKeepsEveryPage() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let input = folder.url.appendingPathComponent("in.pdf")
        let output = folder.url.appendingPathComponent("out.pdf")
        try EngineTestPdf.write(to: input, pages: 4)

        try await BundledQPDF(executable: Self.vendored).rewriteLossless(input, to: output, timeLimit: 30)

        let document = try #require(PDFDocument(url: output))
        #expect(document.pageCount == 4)
    }

    @Test func aFileThatIsNotAPdfFails() async throws {
        let folder = try EngineTestFolder()
        defer { folder.remove() }
        let input = folder.url.appendingPathComponent("in.pdf")
        try Data("not a pdf".utf8).write(to: input)

        await #expect(throws: QPDFError.failed(exitCode: 2)) {
            try await BundledQPDF(executable: Self.vendored)
                .rewriteLossless(input, to: folder.url.appendingPathComponent("out.pdf"), timeLimit: 30)
        }
    }

    @Test func aMissingProgramAndTheTimeLimitAreReported() async throws {
        await #expect(throws: QPDFError.missing) {
            try await BundledQPDF(executable: URL(fileURLWithPath: "/nonexistent/qpdf")).run(["x"], timeLimit: 5)
        }
        await #expect(throws: QPDFError.timedOut) {
            try await BundledQPDF(executable: URL(fileURLWithPath: "/bin/sleep")).run(["10"], timeLimit: 0.2)
        }
    }

    @Test func aTestHasNoAppQpdf() {
        #expect(BundledQPDF.inApp() == nil)
    }
}
