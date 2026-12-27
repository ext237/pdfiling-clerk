// needs: swift
// run: swift test --package-path ClerkKit --filter HTMLCleanerRemote
//
// CLERK-015-T17-SUB1 and SUB2. Covers CLERK-015-R07, R10: nothing in a converted page can load from outside the file.
// Protected: the developer does not change this file.

import ClerkText
import Foundation
import Testing

@Suite struct HTMLCleanerRemoteElementTests {
    @Test func otherElementsThatLoadAreRemoved() {
        let html = """
        <html><body><p>Invoice</p><image src="https://x.example/a.png"><input type="image" src="https://x.example/b.png">
        <bgsound src="https://x.example/c.wav"><p>Total</p></body></html>
        """
        let clean = HTMLCleaner.clean(html).lowercased()

        #expect(!clean.contains("x.example"))
        #expect(clean.contains("invoice"))
        #expect(clean.contains("total"))
    }

    @Test func outsideAddressesInAnyAttributeAreRemovedButLinksStay() {
        let html = """
        <html><body><p src="HTTPS://x.example/1">One</p><span data=" //x.example/2">Two</span>
        <img src="data:image/png;base64,AAAA" longdesc="file:///etc/hosts"><div cite="ftp://x.example/3">Three</div>
        <a href="https://x.example/page">Read more</a></body></html>
        """
        let clean = HTMLCleaner.clean(html).lowercased()

        #expect(clean.components(separatedBy: "x.example").count == 2, "only the link keeps its address")
        #expect(clean.contains("href=\"https://x.example/page\""))
        #expect(!clean.contains("file:"))
        #expect(clean.contains("data:image/png;base64,aaaa"))
        for word in ["one", "two", "three", "read more"] {
            #expect(clean.contains(word), "lost \(word)")
        }
    }

}

@Suite struct HTMLCleanerRemoteStyleTests {
    @Test func styleEscapesAndImageSetsCannotLoad() {
        let html = """
        <html><head><style>p { background: -webkit-image-set("https://x.example/g.png" 1x) }
        q { background: \\75 rl(https://x.example/h.png) }</style></head><body>
        <div style="background: u\\72 l(https://x.example/d.png)">Alpha</div>
        <div style="background-image: image-set('https://x.example/e.png' 1x, url(https://x.example/f.png) 2x)">Beta</div>
        <div style="background: url(data:image/png;base64,BBBB)">Gamma</div></body></html>
        """
        let clean = HTMLCleaner.clean(html).lowercased()

        #expect(!clean.contains("x.example"))
        #expect(clean.contains("url(data:image/png;base64,bbbb)"))
        for word in ["alpha", "beta", "gamma"] {
            #expect(clean.contains(word), "lost \(word)")
        }
    }
}
