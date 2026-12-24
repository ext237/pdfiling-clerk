@testable import ClerkText
import Testing

@Suite struct TextDatesPartsTests {
    private static func sorted(_ dates: [FoundDate]) -> [String] {
        dates.sorted { $0.range.lowerBound < $1.range.lowerBound }.map(\.value)
    }

    @Test func valuesAreRealDates() {
        #expect(TextDates.value(year: 2026, month: 1, day: 15) == "2026-01-15")
        #expect(TextDates.value(year: 2026, month: 4, day: nil) == "2026-04")
        #expect(TextDates.value(year: 2024, month: 2, day: 29) == "2024-02-29")
        #expect(TextDates.value(year: 2000, month: 2, day: 29) == "2000-02-29")
        #expect(TextDates.value(year: 2025, month: 2, day: 29) == nil)
        #expect(TextDates.value(year: 1900, month: 2, day: 29) == nil)
        #expect(TextDates.value(year: 2026, month: 4, day: 31) == nil)
        #expect(TextDates.value(year: 2026, month: 13, day: 1) == nil)
        #expect(TextDates.value(year: 2026, month: 0, day: nil) == nil)
        #expect(TextDates.value(year: 1850, month: 1, day: 1) == nil)
        #expect(TextDates.value(year: 2026, month: 1, day: 0) == nil)
    }

    @Test func monthNamesGiveNumbers() {
        #expect(TextDates.monthNumber("January") == 1)
        #expect(TextDates.monthNumber("SEPT") == 9)
        #expect(TextDates.monthNumber("sep") == 9)
        #expect(TextDates.monthNumber("dec") == 12)
        #expect(TextDates.monthNumber("Ma") == nil)
        #expect(TextDates.monthNumber("Date") == nil)
    }

    @Test func numberDatesAreFound() {
        #expect(Self.sorted(TextDates.numberDates(in: "Due 2026-01-15 now")) == ["2026-01-15"])
        #expect(Self.sorted(TextDates.numberDates(in: "Date: 01/15/2026")) == ["2026-01-15"])
        #expect(Self.sorted(TextDates.numberDates(in: "Date: 1/5/26")) == ["2026-01-05"])
        #expect(Self.sorted(TextDates.numberDates(in: "Date: 15.01.2026")) == ["2026-01-15"])
        #expect(Self.sorted(TextDates.numberDates(in: "31/01/2026")) == ["2026-01-31", "2026-01"])
        #expect(Self.sorted(TextDates.numberDates(in: "Period: 04/2026")) == ["2026-04"])
        #expect(Self.sorted(TextDates.numberDates(in: "13/13/2026 and 1/2/1850 and $1,234.56 and 123456789")) == [])
        let found = TextDates.numberDates(in: "Period: 04/2026")
        #expect(found.first?.precision == .month)
    }

    @Test func numberDatesKeepOverlaps() {
        #expect(Self.sorted(TextDates.numberDates(in: "Paid 11/1/2026")) == ["2026-11-01", "2026-01"])
    }

    @Test func namedDatesAreFound() {
        #expect(Self.sorted(TextDates.namedDates(in: "Statement Date: January 15, 2026")) == ["2026-01-15"])
        #expect(Self.sorted(TextDates.namedDates(in: "on Sept. 3rd 2025.")) == ["2025-09-03"])
        #expect(Self.sorted(TextDates.namedDates(in: "on 21st DECEMBER, 2024")) == ["2024-12-21", "2024-12"])
        #expect(Self.sorted(TextDates.namedDates(in: "Feb 29, 2025")) == [])
        let month = TextDates.namedDates(in: "Period: March 2026")
        #expect(month.map(\.value) == ["2026-03"])
        #expect(month.first?.precision == .month)
    }

    @Test func namedDatesKeepOverlaps() {
        #expect(Self.sorted(TextDates.namedDates(in: "on 3 Feb 2024")) == ["2024-02-03", "2024-02"])
    }
}
