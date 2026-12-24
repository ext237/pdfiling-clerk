import ClerkModel
import ClerkText
import Testing

@Suite struct TextDatesTests {
    private static func values(_ text: String) -> [String] {
        TextDates.find(in: text).map(\.value)
    }

    @Test func numericDatesAreFound() {
        #expect(Self.values("Due 2026-01-15 now") == ["2026-01-15"])
        #expect(Self.values("Date: 01/15/2026") == ["2026-01-15"])
        #expect(Self.values("Date: 1/5/26") == ["2026-01-05"])
        #expect(Self.values("Date: 15.01.2026") == ["2026-01-15"])
        #expect(Self.values("Date: 03-04-2026") == ["2026-03-04"])
    }

    @Test func monthNamesAreFound() {
        #expect(Self.values("Statement Date: January 15, 2026") == ["2026-01-15"])
        #expect(Self.values("on Sept. 3rd 2025.") == ["2025-09-03"])
        #expect(Self.values("on 3 Feb 2024") == ["2024-02-03"])
        #expect(Self.values("on 21st DECEMBER, 2024") == ["2024-12-21"])
        #expect(Self.values("Period: March 2026") == ["2026-03"])
        #expect(Self.values("Period: 04/2026") == ["2026-04"])
    }

    @Test func precisionAndRangeAreKept() throws {
        let text = "Billed March 2026, paid 04/02/2026."
        let found = TextDates.find(in: text)
        #expect(found.map(\.precision) == [.month, .day])
        let first = try #require(found.first)
        #expect(String(text[first.range]) == "March 2026")
        #expect(String(text[found[1].range]) == "04/02/2026")
    }

    @Test func impossibleDatesAndNumbersAreNotDates() {
        #expect(Self.values("Account 123456789") == [])
        #expect(Self.values("13/13/2026 and 2026-02-30 and 1/2/1850") == [])
        #expect(Self.values("Total $1,234.56") == [])
        #expect(Self.values("Feb 29, 2024 but not Feb 29, 2025") == ["2024-02-29"])
    }

    @Test func aDayAboveTwelveGoesFirst() {
        #expect(Self.values("31/01/2026") == ["2026-01-31"])
    }

    @Test func overlapsKeepTheLongerDate() {
        #expect(Self.values("Paid 11/1/2026") == ["2026-11-01"])
        #expect(Self.values("January 15, 2026") == ["2026-01-15"])
    }

    @Test func aMethodWithNoLabelTakesTheFirstDateOfItsPrecision() {
        let text = "Period March 2026. Issued 04/02/2026. Due 04/20/2026."
        #expect(TextDates.date(using: DateMethod(label: nil, precision: .day), in: text) == "2026-04-02")
        #expect(TextDates.date(using: DateMethod(label: nil, precision: .month), in: text) == "2026-03")
        #expect(TextDates.date(using: DateMethod(label: nil, precision: .year), in: text) == "2026")
        #expect(TextDates.date(using: DateMethod(label: nil, precision: .day), in: "no date") == nil)
    }

    @Test func aMethodWithALabelTakesTheDateAfterIt() {
        let text = "Issued 04/02/2026. Statement date: April 30, 2026. Due 05/20/2026."
        #expect(TextDates.date(using: DateMethod(label: "Statement Date", precision: .day), in: text) == "2026-04-30")
        #expect(TextDates.date(using: DateMethod(label: "due", precision: .month), in: text) == "2026-05")
        #expect(TextDates.date(using: DateMethod(label: "Closing", precision: .day), in: text) == nil)
    }

    @Test func aLabelDateMustBeClose() {
        let far = "Statement date: see the second page for details about your account and more. 04/02/2026"
        #expect(TextDates.date(using: DateMethod(label: "Statement date", precision: .day), in: far) == nil)
        let twice = "Statement date: unknown. Statement date: 04/02/2026"
        #expect(TextDates.date(using: DateMethod(label: "Statement date", precision: .day), in: twice) == "2026-04-02")
    }

    @Test func aDateWithLessPrecisionDoesNotCount() {
        let text = "Date: March 2026, then 04/02/2026"
        #expect(TextDates.date(using: DateMethod(label: "Date", precision: .day), in: text) == "2026-04-02")
    }
}
