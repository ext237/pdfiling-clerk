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
        #expect(FilingName.make(date: "2021", entity: "...", documentType: "Bill") == nil)
        #expect(FilingName.make(date: "2021", entity: "Acme", documentType: " ") == nil)
        #expect(FilingName.make(date: "2021", entity: "a/b", documentType: "c:d") == "2021 - a-b - c-d.pdf")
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
        #expect(FilingName.available(date: "2021", entity: "...", documentType: "B", exists: { _ in false }) == nil)
    }
}
