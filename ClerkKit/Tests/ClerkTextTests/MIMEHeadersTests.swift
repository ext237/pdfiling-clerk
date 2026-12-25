// needs: swift
// run: swift test --package-path ClerkKit --filter MIMEHeadersTests
//
// CLERK-015-T06-SUB2. Covers CLERK-015-R06. Protected: the developer does not change this file.

import ClerkText
import Foundation
import Testing

@Suite struct MIMEHeadersTests {
    @Test func foldedLinesAreJoinedAndNamesKeepTheirCase() {
        let block = "From: Ann <ann@example.com>\r\nSubject: Your invoice\r\n for March\r\nX-Note: one\n\ttwo\nno colon here\nTo: bob@example.com"
        let fields = MIMEHeaders.parse(block)

        #expect(fields.map(\.name) == ["From", "Subject", "X-Note", "To"])
        #expect(fields[1].value == "Your invoice for March")
        #expect(fields[2].value == "one two")
        #expect(MIMEHeaders.value("subject", in: fields) == "Your invoice for March")
        #expect(MIMEHeaders.value("Cc", in: fields) == nil)
    }

    @Test func parametersAreFoundWithOrWithoutQuotes() {
        let type = "multipart/mixed; boundary=\"b1=_x\"; charset=UTF-8"
        #expect(MIMEHeaders.parameter("boundary", in: type) == "b1=_x")
        #expect(MIMEHeaders.parameter("CHARSET", in: type) == "UTF-8")
        #expect(MIMEHeaders.parameter("name", in: type) == nil)
        #expect(MIMEHeaders.parameter("filename", in: "attachment; filename=bill.pdf") == "bill.pdf")
    }

    @Test func encodedWordsAreDecoded() {
        #expect(MIMEHeaders.decodeWords("=?utf-8?B?SGVsbG8gd29ybGQ=?=") == "Hello world")
        #expect(MIMEHeaders.decodeWords("=?ISO-8859-1?Q?Caf=E9_bill?=") == "Café bill")
        #expect(MIMEHeaders.decodeWords("Re: =?utf-8?Q?caf=C3=A9?= =?utf-8?Q?_menu?= today") == "Re: café menu today")
        #expect(MIMEHeaders.decodeWords("Plain subject") == "Plain subject")
    }
}
