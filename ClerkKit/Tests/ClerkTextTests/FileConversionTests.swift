// needs: swift
// run: swift test --package-path ClerkKit --filter FileConversionTests
//
// CLERK-015-T08. Covers CLERK-015-R04 to R06, R09. Protected: the developer does not change this file.

import ClerkModel
import ClerkText
import Foundation
import PDFKit
import Testing

@MainActor
@Suite struct FileConversionTests {
    static let paper = CGSize(width: 612, height: 792)

    @Test func eachKindBecomesAPdfNamedAsTheFile() async throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let out = folder.appendingPathComponent("out")
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let photo = folder.appendingPathComponent("receipt photo.jpg")
        try ConvertSample.write([try ConvertSample.picture(width: 800, height: 1200)], to: photo, type: "public.jpeg")
        let letter = folder.appendingPathComponent("letter.txt")
        try Data("Dear Bob, your policy renews in May.".utf8).write(to: letter)
        let email = folder.appendingPathComponent("bill.eml")
        try Data(EmailSample.plain.utf8).write(to: email)

        let photoPDF = try await FileConversion.convert(photo, kind: .image, paper: Self.paper, into: out)
        let letterPDF = try await FileConversion.convert(letter, kind: .document, paper: Self.paper, into: out)
        let emailPDF = try await FileConversion.convert(email, kind: .email, paper: Self.paper, into: out)

        #expect(photoPDF == out.appendingPathComponent("receipt photo.pdf"))
        #expect(PDFDocument(url: photoPDF)?.pageCount == 1)
        #expect(letterPDF.lastPathComponent == "letter.pdf")
        #expect(PDFDocument(url: letterPDF)?.string?.contains("your policy renews in May") == true)
        #expect(emailPDF.lastPathComponent == "bill.pdf")
        let emailText = PDFDocument(url: emailPDF)?.string ?? ""
        #expect(emailText.contains("Subject: Your bill for March"))
        #expect(emailText.contains("Your bill is ready."))
    }

    @Test func aFileOverTheLimitOrUnreadableIsRefused() async throws {
        let folder = try ConvertSample.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let big = folder.appendingPathComponent("huge.txt")
        FileManager.default.createFile(atPath: big.path, contents: nil)
        let handle = try FileHandle(forWritingTo: big)
        try handle.truncate(atOffset: UInt64(FileConversion.sizeLimit + 1))
        try handle.close()
        let broken = folder.appendingPathComponent("broken.png")
        try Data("not a picture".utf8).write(to: broken)

        await #expect(throws: ConversionError.tooLarge) {
            try await FileConversion.convert(big, kind: .document, paper: Self.paper, into: folder)
        }
        await #expect(throws: ConversionError.unreadable) {
            try await FileConversion.convert(broken, kind: .image, paper: Self.paper, into: folder)
        }
        #expect(ConversionError.unreadable.reason == "The file could not be turned into a PDF.")
    }
}
