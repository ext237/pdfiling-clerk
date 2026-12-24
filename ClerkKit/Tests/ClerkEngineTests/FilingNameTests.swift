// needs: swift
// run: swift test --package-path ClerkKit --filter FilingNameTests
//
// Acceptance tests of CLERK-004-T05. Protected: the developer does not change this file.
// Covers CLERK-004-R15, CLERK-004-R16, CLERK-004-R19. Automates the name part of CLERK-004-S01.

import ClerkEngine
import Foundation
import Testing

@Suite struct FilingNameTests {

    @Test func namesFollowDatePrecision() {
        #expect(FilingName.make(date: "2021-03-31", entity: "Citizens Bank", documentType: "Statement")
            == "2021-03-31 - Citizens Bank - Statement.pdf")
        #expect(FilingName.make(date: "2021-03", entity: "Citizens Bank", documentType: "Statement")
            == "2021-03 - Citizens Bank - Statement.pdf")
        #expect(FilingName.make(date: "2021", entity: "City of Dayton", documentType: "Tax Bill")
            == "2021 - City of Dayton - Tax Bill.pdf")
        #expect(FilingName.make(date: "2021", entity: "City of Dayton", documentType: "Tax Bill", suffix: 2)
            == "2021 - City of Dayton - Tax Bill (2).pdf")
    }

    @Test func namesAreOneSafeComponent() {
        #expect(FilingName.sanitize("../../etc/passwd") == "-..-etc-passwd")
        #expect(FilingName.sanitize("A:B\\C/D") == "A-B-C-D")
        #expect(FilingName.sanitize("Bank\u{0}\nName") == "Bank--Name")
        #expect(FilingName.sanitize(".hidden") == "hidden")
        #expect(FilingName.sanitize(" . Acme ") == "Acme")
        #expect(FilingName.sanitize("Account 12345678") == "Account [removed]")
        #expect(FilingName.sanitize("Refund $1,204.55") == "Refund [removed]")
        #expect(FilingName.sanitize("   ") == nil)
        #expect(FilingName.sanitize("...") == nil)
        #expect(FilingName.make(date: "2021", entity: "...", documentType: "Bill") == "2021 - Bill.pdf")
        #expect(FilingName.make(date: "2021", entity: "Acme", documentType: " ") == "2021 - Acme.pdf")
        #expect(FilingName.make(date: "2021", entity: "...", documentType: nil) == nil)
        #expect(FilingName.make(date: "2021", entity: "a/b", documentType: "c:d") == "2021 - a-b - c-d.pdf")
    }

    // Owner, 2026-12-24: a missing part is left out, a missing date is Date Unknown,
    // and the original name takes the place of a missing issuer and type.
    @Test func missingPartsAreLeftOut() {
        #expect(FilingName.make(date: nil, entity: "Citizens Bank", documentType: "Statement")
            == "Date Unknown - Citizens Bank - Statement.pdf")
        #expect(FilingName.make(date: "", entity: nil, documentType: "Menu", fallback: "scan 7")
            == "Date Unknown - Menu.pdf")
        #expect(FilingName.make(date: "2021-03", entity: "Citizens Bank", documentType: nil)
            == "2021-03 - Citizens Bank.pdf")
        #expect(FilingName.make(date: "2021-03-31", entity: nil, documentType: nil, fallback: "Scan 0042")
            == "2021-03-31 - Scan 0042.pdf")
        #expect(FilingName.make(date: "2021", entity: nil, documentType: nil, fallback: "Scan", suffix: 3)
            == "2021 - Scan (3).pdf")
        #expect(FilingName.make(date: "2021", entity: nil, documentType: nil, fallback: "...") == nil)
        let long = String(repeating: "x", count: 400)
        let name = FilingName.make(date: nil, entity: long, documentType: nil)
        #expect(name.map { $0.utf8.count <= FilingName.maxBytes } == true)
    }

    @Test func longNamesStayWithin255Bytes() throws {
        let entity = String(repeating: "é", count: 200)
        let type = String(repeating: "a", count: 100)

        let name = try #require(FilingName.make(date: "2021-03-31", entity: entity, documentType: type, suffix: 12))

        #expect(name.utf8.count <= FilingName.maxBytes)
        #expect(name.utf8.count >= FilingName.maxBytes - 2)
        #expect(name.hasPrefix("2021-03-31 - é"))
        #expect(name.hasSuffix("a (12).pdf"))
        #expect(name.components(separatedBy: " - ").count == 3)
        #expect(!name.contains(" .pdf"))
    }

    @Test func existingNamesGetASuffix() {
        let taken: Set = [
            "2021-03-31 - Citizens Bank - Statement.pdf",
            "2021-03-31 - Citizens Bank - Statement (2).pdf",
        ]
        #expect(FilingName.available(
            date: "2021-03-31", entity: "Citizens Bank", documentType: "Statement", exists: { taken.contains($0) })
            == "2021-03-31 - Citizens Bank - Statement (3).pdf")
        #expect(FilingName.available(
            date: "2021-03-31", entity: "Other Bank", documentType: "Statement", exists: { taken.contains($0) })
            == "2021-03-31 - Other Bank - Statement.pdf")
        #expect(FilingName.available(date: "2021", entity: "A", documentType: "B", exists: { _ in true }) == nil)
        #expect(FilingName.available(date: "2021", entity: "...", documentType: nil, exists: { _ in false }) == nil)
    }
}
