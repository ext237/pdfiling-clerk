// needs: swift
// run: swift test --package-path ClerkKit --filter MIMEDecodingTests
//
// CLERK-015-T06-SUB1. Covers CLERK-015-R06. Protected: the developer does not change this file.

import ClerkText
import Foundation
import Testing

@Suite struct MIMEDecodingTests {
    @Test func base64IgnoresLineBreaksAndCase() {
        let body = Data("SGVsbG8s\r\nIHdvcmxk\nIQ==".utf8)
        #expect(MIMEDecoding.decode(body, transferEncoding: "BASE64") == Data("Hello, world!".utf8))
    }

    @Test func quotedPrintableJoinsSoftBreaksAndDecodesBytes() {
        let body = Data("Caf=C3=A9 au l=\r\nait =3D good=\nness".utf8)
        let decoded = MIMEDecoding.decode(body, transferEncoding: "quoted-printable")
        #expect(String(data: decoded, encoding: .utf8) == "Café au lait = goodness")
    }

    @Test func otherEncodingsKeepTheBytes() {
        let body = Data("plain =41 text".utf8)
        #expect(MIMEDecoding.decode(body, transferEncoding: "7bit") == body)
        #expect(MIMEDecoding.decode(body, transferEncoding: nil) == body)
    }

    @Test func textIsReadInItsCharacterSet() {
        #expect(MIMEDecoding.string(Data([0x43, 0x61, 0x66, 0xE9]), charset: "ISO-8859-1") == "Café")
        #expect(MIMEDecoding.string(Data("Café".utf8), charset: "utf-8") == "Café")
        #expect(MIMEDecoding.string(Data("Café".utf8), charset: nil) == "Café")
        #expect(MIMEDecoding.string(Data([0x80, 0x93]), charset: "windows-1252") == "€“")
        // Bytes that are not valid UTF-8 fall back to ISO Latin 1.
        #expect(MIMEDecoding.string(Data([0x43, 0x61, 0x66, 0xE9]), charset: "utf-8") == "Café")
        #expect(MIMEDecoding.string(Data("abc".utf8), charset: "no-such-set") == "abc")
    }
}
