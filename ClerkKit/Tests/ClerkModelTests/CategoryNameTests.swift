// needs: swift
// run: swift test --package-path ClerkKit --filter CategoryNameTests
//
// Acceptance tests of CLERK-007-T02. Protected: the developer does not change this file.
// Covers CLERK-007-R09, R10, R12, R13, R14, R23, R28, R29. Automates CLERK-007-S01, S02, S03.

import ClerkModel
import Foundation
import Testing

@Suite struct CategoryNameTests {

    private static let profileID = UUID()

    private static func category(_ name: String, checked: Bool = true, removed: Bool = false) -> FilingCategory {
        FilingCategory(id: UUID(), profileID: profileID, name: name, checked: checked, removed: removed, source: .starter)
    }

    private static let categories = FilingCategory.starterCategoryNames.map { category($0) }

    private static func named(_ name: String) -> FilingCategory? {
        categories.first { $0.name == name }
    }

    // SUB1. The match ignores case, spaces, hyphens, underscores, a final "s", and filler words.
    @Test func matchIgnoresCaseSpacingPluralsAndFillerWords() throws {
        let banks = try #require(Self.named("Banks"))
        for text in ["banks", "Bank", "bank-documents", "BANK_FILES", " Banks ", "Bank Records", "banks docs"] {
            #expect(CategoryName.check(text, in: Self.categories) == .existing(banks), "\(text)")
        }
        let cards = try #require(Self.named("Credit Cards"))
        for text in ["credit card", "Credit-Cards", "creditcards", "Credit Card Papers"] {
            #expect(CategoryName.check(text, in: Self.categories) == .existing(cards), "\(text)")
        }
        #expect(CategoryName.comparisonKey("Bank-Documents") == CategoryName.comparisonKey("banks"))
        #expect(CategoryName.comparisonKey("Medical and Dental") == "medicalanddental")
        #expect(CategoryName.check("Pets", in: Self.categories) == .new("Pets"))
        #expect(CategoryName.check("  Pets  ", in: Self.categories) == .new("Pets"))
        #expect(CategoryName.check("   ", in: Self.categories) == .refused(.empty))
    }

    // SUB1. A match with an unchecked or removed category is not allowed. A checked match comes first.
    @Test func uncheckedOrRemovedMatchIsNotAllowed() {
        let water = Self.category("Water", checked: false)
        let gas = Self.category("Gas", removed: true)
        let oldBills = Self.category("Bills", removed: true)
        let bills = Self.category("Bills")
        let list = [water, gas, oldBills, bills]
        #expect(CategoryName.check("water", in: list) == .notAllowed(water))
        #expect(CategoryName.check("GAS", in: list) == .notAllowed(gas))
        #expect(CategoryName.check("bill", in: list) == .existing(bills))
    }

    // SUB2. Each name that is not one safe path component, or is too long, is refused.
    @Test func unsafeAndLongNamesAreRefused() {
        for text in ["../outside", "a/b", ".hidden", "..", ".", "a:b", "Tab\tName", "Bell\u{07}", "Line\nBreak"] {
            #expect(CategoryName.problem(text) == .unsafe, "\(text)")
            #expect(CategoryName.check(text, in: Self.categories) == .refused(.unsafe), "\(text)")
        }
        #expect(CategoryName.problem(String(repeating: "a", count: 61)) == .tooLong)
        #expect(CategoryName.problem(String(repeating: "é", count: 60)) == nil)
        #expect(CategoryName.problem("") == .empty)
    }

    // SUB2. A run of 6 or more digits, or a money amount, is refused. Short numbers are allowed.
    @Test func privateDataIsRefused() {
        for text in ["Account 12345678", "Acct 123-456-789", "Card 4111 1111", "Refund $1,250.00", "Bills 1250.00", "€50 Gifts", "Pay 30 USD"] {
            #expect(CategoryName.problem(text) == .privateData, "\(text)")
        }
        for text in ["2026 Taxes", "Form 1099", "Pets", "Home Office"] {
            #expect(CategoryName.problem(text) == nil, "\(text)")
        }
    }

    // SUB2. Reserved names are refused, ignoring case, spaces, hyphens, and a final "s".
    @Test func reservedNamesAreRefused() {
        for text in ["needs-review", "Needs Review", "POSSIBLE DUPLICATES", "Possible Duplicate", "Password Protected"] {
            #expect(CategoryName.problem(text) == .reserved, "\(text)")
            #expect(CategoryName.check(text, in: Self.categories) == .refused(.reserved), "\(text)")
        }
    }
}
