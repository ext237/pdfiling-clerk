// needs: swift
// run: swift test --package-path ClerkKit --filter OllamaAddressTests
//
// Acceptance tests of CLERK-003-T01-SUB1. Protected: the developer does not change this file.
// Covers CLERK-003-R03. Automates the Ollama part of CLERK-003-S05.

import ClerkClassify
import Foundation
import Testing

@Suite struct OllamaAddressTests {

    @Test func acceptsLoopbackAddresses() {
        let allowed = [
            "http://localhost:11434",
            "http://127.0.0.1:11434",
            "http://[::1]:11434",
            "http://LOCALHOST:11434/",
            "https://localhost:8443",
            "http://localhost",
        ]
        for text in allowed {
            #expect(OllamaAddress.check(text) != nil, "\(text)")
        }
        #expect(OllamaAddress.check(OllamaAddress.defaultAddress)?.absoluteString == "http://localhost:11434")
    }

    @Test func refusesOtherAddresses() {
        let refused = [
            "",
            "localhost:11434",
            "ftp://localhost:11434",
            "file:///tmp/ollama",
            "http://192.168.1.5:11434",
            "http://127.0.0.2:11434",
            "http://localhost.example.com:11434",
            "http://user@localhost:11434",
            "http://localhost@example.com",
            "http://localhost:11434/api",
            "http://localhost:11434?debug=1",
            "http://localhost:11434#top",
            " http://localhost:11434",
        ]
        for text in refused {
            #expect(OllamaAddress.check(text) == nil, "\(text)")
        }
    }
}
