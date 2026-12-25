// needs: swift
// run: swift test --package-path ClerkKit --filter EmailTextTests
//
// CLERK-015-T07. Covers CLERK-015-R06, R07. Protected: the developer does not change this file.

import AppKit
import ClerkText
import Foundation
import Testing

@MainActor
@Suite struct EmailTextTests {
    private static func attachments(_ text: NSAttributedString) -> Int {
        var count = 0
        text.enumerateAttribute(.attachment, in: NSRange(location: 0, length: text.length)) { value, _, _ in
            if value != nil { count += 1 }
        }
        return count
    }

    private static func message(html: String?, text: String?, cc: String = "", attachments: [String] = []) -> EmailMessage {
        EmailMessage(
            from: "Ann <ann@example.com>", to: "bob@example.com", cc: cc, date: "Tue, 3 Mar 2026",
            subject: "Bill", html: html, text: text,
            pictures: [InlinePicture(contentID: "logo@shop", mimeType: "image/png", data: Data(base64Encoded: EmailSample.pixel) ?? Data())],
            attachments: attachments)
    }

    @Test func theHeaderBlockComesFirstWithBoldLabels() throws {
        let text = EmailText.attributed(Self.message(html: nil, text: "Hello Bob"))
        let lines = text.string.components(separatedBy: "\n")

        #expect(lines.prefix(4) == ["From: Ann <ann@example.com>", "To: bob@example.com", "Date: Tue, 3 Mar 2026", "Subject: Bill"])
        #expect(!text.string.contains("Cc:"))
        #expect(text.string.contains("Hello Bob"))
        let font = text.attribute(.font, at: 0, effectiveRange: nil) as? NSFont
        #expect(font?.fontDescriptor.symbolicTraits.contains(.bold) == true)
    }

    @Test func ccShowsWhenPresentAndAttachmentsAreListed() {
        let text = EmailText.attributed(Self.message(html: nil, text: "Hi", cc: "eve@example.com", attachments: ["a.pdf", "b.csv"]))

        #expect(text.string.contains("Cc: eve@example.com"))
        #expect(text.string.contains("Attachments:\na.pdf\nb.csv"))
    }

    @Test func htmlShowsItsInlinePictureButNoRemoteOne() {
        let html = "<p>Total 12</p><img src=\"cid:logo@shop\"><img src=\"https://x.example/open.gif\">"
        let text = EmailText.attributed(Self.message(html: html, text: "plain version"))

        #expect(text.string.contains("Total 12"))
        #expect(!text.string.contains("plain version"))
        #expect(Self.attachments(text) == 1)
    }
}
