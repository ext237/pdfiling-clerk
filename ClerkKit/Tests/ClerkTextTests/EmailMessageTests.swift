// needs: swift
// run: swift test --package-path ClerkKit --filter EmailMessageTests
//
// CLERK-015-T06-SUB4. Covers CLERK-015-R06. Protected: the developer does not change this file.

import ClerkText
import Foundation
import Testing

@Suite struct EmailMessageTests {
    @Test func aPlainEmailGivesItsHeadersAndText() throws {
        let message = try #require(EmailMessage.read(Data(EmailSample.plain.utf8)))

        #expect(message.from == "Ann Lee <ann@example.com>")
        #expect(message.to == "Bob <bob@example.com>")
        #expect(message.cc == "")
        #expect(message.date == "Tue, 3 Mar 2026 09:15:00 -0600")
        #expect(message.subject == "Your bill for March – Citizens")
        #expect(message.html == nil)
        #expect(message.text?.contains("Your bill is ready.") == true)
        #expect(message.pictures.isEmpty)
        #expect(message.attachments.isEmpty)
    }

    @Test func aRichEmailGivesItsBodiesPicturesAndAttachments() throws {
        let message = try #require(EmailMessage.read(Data(EmailSample.rich.utf8)))

        #expect(message.cc == "ann@example.com")
        #expect(message.subject == "Receipt 42")
        #expect(message.text?.contains("Thanks for your order. Total 12.") == true)
        #expect(message.html?.contains("Café") == true)
        #expect(message.html?.contains("cid:logo@shop") == true)
        #expect(message.pictures.count == 1)
        #expect(message.pictures.first?.contentID == "logo@shop")
        #expect(message.pictures.first?.mimeType == "image/png")
        #expect(message.pictures.first?.data == Data(base64Encoded: EmailSample.pixel))
        #expect(message.attachments == ["Receipt 42.pdf", "items.csv"])
    }

    @Test func bytesThatAreNoEmailGiveNil() {
        #expect(EmailMessage.read(Data("just some words\nand more".utf8)) == nil)
        #expect(EmailMessage.read(Data()) == nil)
    }
}
