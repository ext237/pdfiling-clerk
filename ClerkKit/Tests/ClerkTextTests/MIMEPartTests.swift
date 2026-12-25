// needs: swift
// run: swift test --package-path ClerkKit --filter MIMEPartTests
//
// CLERK-015-T06-SUB3. Covers CLERK-015-R06. Protected: the developer does not change this file.

import ClerkText
import Foundation
import Testing

@Suite struct MIMEPartTests {
    static let email = """
    From: Ann <ann@example.com>\r
    Subject: Bill\r
    Content-Type: multipart/mixed; boundary="outer"\r
    \r
    This is a message in MIME format.\r
    --outer\r
    Content-Type: multipart/alternative; boundary=inner\r
    \r
    --inner\r
    Content-Type: text/plain; charset=utf-8\r
    Content-Transfer-Encoding: quoted-printable\r
    \r
    Total: 10 =E2=82=AC\r
    --inner\r
    Content-Type: TEXT/HTML; charset=utf-8\r
    \r
    <p>Total: 10</p>\r
    --inner--\r
    --outer\r
    Content-Type: application/pdf; name="bill.pdf"\r
    Content-Disposition: attachment; filename="bill.pdf"\r
    Content-Transfer-Encoding: base64\r
    \r
    JVBERi0xLjQ=\r
    --outer--\r
    Goodbye text after the end.\r
    """

    @Test func partsAreSplitAndDecoded() throws {
        let root = MIMEPart.parse(Data(Self.email.utf8))

        #expect(root.contentType == "multipart/mixed")
        #expect(MIMEHeaders.value("Subject", in: root.headers) == "Bill")
        #expect(root.body.isEmpty)
        #expect(root.parts.count == 2)
        let alternative = root.parts[0]
        #expect(alternative.contentType == "multipart/alternative")
        #expect(alternative.parts.map(\.contentType) == ["text/plain", "text/html"])
        #expect(String(data: alternative.parts[0].body, encoding: .utf8)?.hasPrefix("Total: 10 €") == true)
        #expect(String(data: alternative.parts[1].body, encoding: .utf8)?.contains("<p>Total: 10</p>") == true)
        let attachment = root.parts[1]
        #expect(attachment.contentType == "application/pdf")
        #expect(attachment.body == Data("%PDF-1.4".utf8))
    }

    @Test func aSinglePartMessageWithLineFeedsOnly() {
        let part = MIMEPart.parse(Data("Subject: Hi\nContent-Transfer-Encoding: base64\n\nSGk=\n".utf8))

        #expect(part.contentType == "text/plain")
        #expect(part.parts.isEmpty)
        #expect(part.body == Data("Hi".utf8))
    }
}
