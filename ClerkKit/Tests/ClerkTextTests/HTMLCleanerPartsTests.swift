// needs: swift
// run: swift test --package-path ClerkKit --filter HTMLCleaner
//
// CLERK-015-T03-SUB1..SUB3. Covers CLERK-015-R07. Protected: the developer does not change this file.

import ClerkText
import Foundation
import Testing

/// Parses `html` the way `HTMLCleaner.clean` does.
private func root(_ html: String) throws -> XMLElement {
    let document = try XMLDocument(data: Data(html.utf8), options: [.documentTidyHTML])
    return try #require(document.rootElement())
}

@Suite struct HTMLCleanerElementTests {
    @Test func outsideElementsAreRemovedAndTheTextStays() throws {
        let html = """
        <html><head><base href="http://x.example/"><meta charset="utf-8"><link rel="stylesheet" href="a.css">
        <script>alert(1)</script></head><body><p>Invoice</p><iframe src="f"></iframe><object data="o"></object>
        <embed src="e"><video src="v"></video><audio src="a"></audio><form><input name="n"></form>
        <noscript>hidden</noscript><p>Total</p></body></html>
        """
        let element = try root(html)
        HTMLCleaner.removeElements(in: element)
        let text = element.xmlString.lowercased()

        for gone in ["<base", "<meta", "<link", "<script", "alert(1)", "<iframe", "<object", "<embed", "<video",
                     "<audio", "<form", "<input", "<noscript", "hidden"] {
            #expect(!text.contains(gone), "still has \(gone)")
        }
        #expect(text.contains("invoice"))
        #expect(text.contains("total"))
    }

    @Test func onlyPicturesFromInsideTheFileStay() throws {
        let html = """
        <html><body><img src="https://x.example/pixel.gif"><img src="DATA:image/png;base64,AAAA">
        <img alt="no source"><img src="cid:logo"><p>Hello</p></body></html>
        """
        let element = try root(html)
        HTMLCleaner.removePictures(in: element)
        let text = element.xmlString

        #expect(!text.contains("pixel.gif"))
        #expect(!text.contains("no source"))
        #expect(!text.contains("cid:logo"))
        #expect(text.contains("DATA:image/png;base64,AAAA"))
        #expect(text.contains("Hello"))
    }
}

@Suite struct HTMLCleanerAttributeTests {
    @Test func loadingAndEventAttributesAreRemoved() throws {
        let html = """
        <html><body onload="track()"><table background="t.png"><tr><td onClick="x()" class="cell">Total</td></tr>
        </table><img src="data:image/png;base64,AAAA" srcset="big.png 2x" lowsrc="l.png" dynsrc="d.avi" alt="logo">
        <div poster="p.png" style="color: red">Hi</div></body></html>
        """
        let element = try root(html)
        HTMLCleaner.removeAttributes(in: element)
        let text = element.xmlString.lowercased()

        for gone in ["onload", "onclick", "background=", "srcset", "lowsrc", "dynsrc", "poster"] {
            #expect(!text.contains(gone), "still has \(gone)")
        }
        for kept in ["class=\"cell\"", "alt=\"logo\"", "data:image/png;base64,aaaa", "color: red", "total"] {
            #expect(text.contains(kept), "lost \(kept)")
        }
    }
}

@Suite struct HTMLCleanerStyleTests {
    @Test func outsideAddressesInStylesAreRemoved() throws {
        let html = """
        <html><head><style>@import url(http://x.example/i.css);
        body { background: url(http://x.example/b.png); color: #333 }
        .ok { background: url(data:image/png;base64,AAAA) }</style></head>
        <body><p style="background-image:url( 'https://x.example/c.png' ); color: red">Invoice</p></body></html>
        """
        let element = try root(html)
        HTMLCleaner.cleanStyles(in: element)
        let text = element.xmlString.lowercased()

        for gone in ["@import", "i.css", "b.png", "c.png"] {
            #expect(!text.contains(gone), "still has \(gone)")
        }
        for kept in ["color: #333", "color: red", "url(data:image/png;base64,aaaa)", "invoice"] {
            #expect(text.contains(kept), "lost \(kept)")
        }
    }
}
