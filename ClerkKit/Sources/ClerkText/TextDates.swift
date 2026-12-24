import ClerkModel
import Foundation

/// A date found in a text.
public struct FoundDate: Equatable, Sendable {
    /// Where the date is in the text.
    public let range: Range<String.Index>
    /// `YYYY-MM-DD`, or `YYYY-MM` for a month and a year.
    public let value: String
    /// `.day` or `.month`.
    public let precision: DatePrecision

    /// Makes a found date.
    public init(range: Range<String.Index>, value: String, precision: DatePrecision) {
        self.range = range
        self.value = value
        self.precision = precision
    }
}

/// Finds dates in text, with no model. CLERK-008-R02, R15.
public enum TextDates {
    /// The month names of the patterns, long names first.
    static let monthNames = "january|february|march|april|may|june|july|august|september|october|november|december"
        + "|jan|feb|mar|apr|jun|jul|aug|sept|sep|oct|nov|dec"

    /// The dates of `text`, in text order, with no two overlapping.
    public static func find(in text: String) -> [FoundDate] {
        let all = (numberDates(in: text) + namedDates(in: text)).sorted { first, second in
            if first.range.lowerBound != second.range.lowerBound {
                return first.range.lowerBound < second.range.lowerBound
            }
            return first.range.upperBound > second.range.upperBound
        }
        var kept: [FoundDate] = []
        for date in all where kept.last.map({ date.range.lowerBound >= $0.range.upperBound }) ?? true {
            kept.append(date)
        }
        return kept
    }

    /// The date that `method` finds in `text`, cut to its precision (`YYYY-MM-DD`, `YYYY-MM` or `YYYY`), or nil.
    public static func date(using method: DateMethod, in text: String) -> String? {
        guard method.precision != .none else {
            return nil
        }

        let dates = find(in: text)

        // Helper to check if a date is good enough for the method's precision
        func isGoodEnough(_ date: FoundDate) -> Bool {
            switch method.precision {
            case .day:
                return date.precision == .day
            case .month:
                return date.precision == .day || date.precision == .month
            case .year:
                return date.precision == .day || date.precision == .month
            case .none:
                return false
            }
        }

        // Helper to get the length for string prefix based on precision
        func length(for precision: DatePrecision) -> Int {
            switch precision {
            case .day: return 10
            case .month: return 7
            case .year: return 4
            case .none: return 0
            }
        }

        if method.label == nil {
            // Find the first good enough date
            for date in dates {
                if isGoodEnough(date) {
                    let length = length(for: method.precision)
                    return String(date.value.prefix(length))
                }
            }
            return nil
        } else {
            // With a label, search for it and find the next good enough date
            guard let label = method.label else {
                return nil
            }
            var searchStart = text.startIndex

            while true {
                guard let found = text.range(of: label, options: [.caseInsensitive, .diacriticInsensitive], range: searchStart..<text.endIndex) else {
                    return nil
                }

                // Find the first good enough date that comes after this label and is within 40 characters
                for date in dates {
                    if date.range.lowerBound >= found.upperBound,
                       text.distance(from: found.upperBound, to: date.range.lowerBound) <= 40,
                       isGoodEnough(date) {
                        let length = length(for: method.precision)
                        return String(date.value.prefix(length))
                    }
                }

                // Continue searching from after this match
                searchStart = found.upperBound
            }
        }
    }

    /// `YYYY-MM-DD` for a real date from 1900 to 2100, else nil. With `day` nil: `YYYY-MM`.
    static func value(year: Int, month: Int, day: Int?) -> String? {
        guard (1900...2100).contains(year), (1...12).contains(month) else {
            return nil
        }

        guard let day else {
            return String(format: "%04d-%02d", year, month)
        }
        guard (1...daysInMonth(month, year: year)).contains(day) else {
            return nil
        }
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    /// The number of days in a given month and year.
    private static func daysInMonth(_ month: Int, year: Int) -> Int {
        switch month {
        case 1, 3, 5, 7, 8, 10, 12:
            return 31
        case 4, 6, 9, 11:
            return 30
        case 2:
            // Check for leap year
            if (year % 4 == 0 && year % 100 != 0) || year % 400 == 0 {
                return 29
            } else {
                return 28
            }
        default:
            return 31
        }
    }

    /// The month number of a month name (`jan` ... `dec`, `sept`), in any case, or nil.
    static func monthNumber(_ name: String) -> Int? {
        guard name.count >= 3 else {
            return nil
        }

        let lowerName = name.lowercased()
        let monthArray = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
        guard monthNames.split(separator: "|").contains(Substring(lowerName)),
              let index = monthArray.firstIndex(of: String(lowerName.prefix(3))) else {
            return nil
        }
        return index + 1
    }

    /// The dates of the number patterns (1, 2 and 6), in no set order, overlaps kept.
    static func numberDates(in text: String) -> [FoundDate] {
        var results: [FoundDate] = []

        // Pattern 1: \b(\d{4})-(\d{1,2})-(\d{1,2})\b
        let pattern1 = #"\b(\d{4})-(\d{1,2})-(\d{1,2})\b"#
        for match in TextDates.matches(pattern1, in: text) {
            guard let year = Int(match.groups[0]),
                  let month = Int(match.groups[1]),
                  let day = Int(match.groups[2]) else {
                continue
            }

            if let value = TextDates.value(year: year, month: month, day: day) {
                results.append(FoundDate(range: match.range, value: value, precision: .day))
            }
        }

        // Pattern 2: \b(\d{1,2})[/.-](\d{1,2})[/.-](\d{4}|\d{2})\b
        let pattern2 = #"\b(\d{1,2})[/.-](\d{1,2})[/.-](\d{4}|\d{2})\b"#
        for match in TextDates.matches(pattern2, in: text) {
            guard let first = Int(match.groups[0]),
                  let second = Int(match.groups[1]),
                  let written = Int(match.groups[2]) else {
                continue
            }
            let year = match.groups[2].count == 2 ? 2000 + written : written

            // Determine if first is day or month based on the values
            let (month, day): (Int, Int)
            if first > 12 && second <= 12 {
                // First is day, second is month
                month = second
                day = first
            } else {
                // First is month, second is day
                month = first
                day = second
            }

            if let value = TextDates.value(year: year, month: month, day: day) {
                results.append(FoundDate(range: match.range, value: value, precision: .day))
            }
        }

        // Pattern 3: \b(\d{1,2})/(\d{4})\b
        let pattern3 = #"\b(\d{1,2})/(\d{4})\b"#
        for match in TextDates.matches(pattern3, in: text) {
            guard let month = Int(match.groups[0]),
                  let year = Int(match.groups[1]) else {
                continue
            }

            if let value = TextDates.value(year: year, month: month, day: nil) {
                results.append(FoundDate(range: match.range, value: value, precision: .month))
            }
        }

        return results
    }

    /// The dates of the month-name patterns (3, 4 and 5), in no set order, overlaps kept.
    static func namedDates(in text: String) -> [FoundDate] {
        var results: [FoundDate] = []

        // Pattern 1: \b(\#(monthNames))\.?\s+(\d{1,2})(?:st|nd|rd|th)?,?\s+(\d{4})\b
        let pattern1 = #"\b(\#(monthNames))\.?\s+(\d{1,2})(?:st|nd|rd|th)?,?\s+(\d{4})\b"#
        for match in TextDates.matches(pattern1, in: text) {
            let monthName = match.groups[0]
            let dayString = match.groups[1]
            let yearString = match.groups[2]

            guard let day = Int(dayString),
                  let year = Int(yearString) else {
                continue
            }

            guard let monthNumber = TextDates.monthNumber(monthName),
                  let value = TextDates.value(year: year, month: monthNumber, day: day) else {
                continue
            }

            results.append(FoundDate(range: match.range, value: value, precision: .day))
        }

        // Pattern 2: \b(\d{1,2})(?:st|nd|rd|th)?\s+(\#(monthNames))\.?,?\s+(\d{4})\b
        let pattern2 = #"\b(\d{1,2})(?:st|nd|rd|th)?\s+(\#(monthNames))\.?,?\s+(\d{4})\b"#
        for match in TextDates.matches(pattern2, in: text) {
            let dayString = match.groups[0]
            let monthName = match.groups[1]
            let yearString = match.groups[2]

            guard let day = Int(dayString),
                  let year = Int(yearString) else {
                continue
            }

            guard let monthNumber = TextDates.monthNumber(monthName),
                  let value = TextDates.value(year: year, month: monthNumber, day: day) else {
                continue
            }

            results.append(FoundDate(range: match.range, value: value, precision: .day))
        }

        // Pattern 3: \b(\#(monthNames))\.?,?\s+(\d{4})\b
        let pattern3 = #"\b(\#(monthNames))\.?,?\s+(\d{4})\b"#
        for match in TextDates.matches(pattern3, in: text) {
            let monthName = match.groups[0]
            let yearString = match.groups[1]

            guard let year = Int(yearString) else {
                continue
            }

            guard let monthNumber = TextDates.monthNumber(monthName),
                  let value = TextDates.value(year: year, month: monthNumber, day: nil) else {
                continue
            }

            results.append(FoundDate(range: match.range, value: value, precision: .month))
        }

        return results
    }

    /// All matches of `pattern` (case-insensitive) in `text`, each with its groups as strings ("" for a missing group).
    static func matches(_ pattern: String, in text: String) -> [(range: Range<String.Index>, groups: [String])] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return []
        }
        let whole = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: whole).compactMap { match in
            guard let range = Range(match.range, in: text) else { return nil }
            let groups = (1..<match.numberOfRanges).map { index in
                Range(match.range(at: index), in: text).map { String(text[$0]) } ?? ""
            }
            return (range, groups)
        }
    }
}
