// needs: swift
// run: swift test --package-path ClerkKit --filter HTMLCleanerTests
//
// CLERK-015-T03. Covers CLERK-015-R07. Protected: the developer does not change this file.

import ClerkText
import Foundation
import Testing

@Suite struct HTMLCleanerTests {
    static let dirty = """
    <html><head><base href="http://x.example/"><meta http-equiv="refresh" content="0;url=http://x.example/">
    <link rel="stylesheet" href="http://x.example/a.css"><script>alert(1)</script>
    <style>body { background: url(http://x.example/b.png); color: #333 } .ok { background: url(data:image/png;base64,AAAA) }</style></head>
    <body onload="track()"><p style="background-image:url('https://x.example/c.png'); color: red">Invoice <b>42</b></p>
    <img src="https://x.example/pixel.gif" width="1"><img src="data:image/png;base64,AAAA" alt="logo">
    <img srcset="https://x.example/big.png 2x" src="data:image/png;base64,BBBB">
    <iframe src="https://x.example/frame"></iframe><object data="https://x.example/o"></object><embed src="https://x.example/e">
    <video poster="https://x.example/p.png" src="https://x.example/v.mp4"></video><audio src="https://x.example/a.mp3"></audio>
    <table background="https://x.example/t.png"><tr><td onclick="x()">Total</td><td>$10</td></tr></table>
    <a href="https://x.example/pay">Pay online</a><p>Thank you</p></body></html>
    """

    @Test func nothingThatLoadsFromOutsideIsLeft() {
        let clean = HTMLCleaner.clean(Self.dirty).lowercased()

        for gone in ["<script", "<base", "<meta", "<link", "<iframe", "<object", "<embed", "<video", "<audio",
                     "pixel.gif", "srcset", "poster", "background=", "onload", "onclick", "x.example/b.png",
                     "x.example/c.png", "alert(1)"] {
            #expect(!clean.contains(gone), "still has \(gone)")
        }
    }

    @Test func theTextPicturesInsideAndLinksStay() {
        let clean = HTMLCleaner.clean(Self.dirty)

        for kept in ["Invoice", "42", "Total", "$10", "Thank you", "Pay online", "data:image/png;base64,AAAA",
                     "data:image/png;base64,BBBB", "color: red"] {
            #expect(clean.contains(kept), "lost \(kept)")
        }
        // A link is not loaded when the page is drawn, so it stays as text with its address.
        #expect(clean.contains("https://x.example/pay"))
    }

    @Test func plainWordsAndBrokenHtmlStillGiveTheirText() {
        #expect(HTMLCleaner.clean("Just words").contains("Just words"))
        let broken = HTMLCleaner.clean("<p>Open <b>bold<p>next <img src=http://x.example/i.png>")
        #expect(broken.contains("bold"))
        #expect(broken.contains("next"))
        #expect(!broken.contains("x.example"))
    }
}
