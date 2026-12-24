import Foundation
import ClerkModel

extension TextDates {
    /// All matches of `pattern` (case-insensitive) in `text`, each with its groups as strings ("" for a missing group).
    static func matches(_ pattern: String, in text: String) -> [(range: Range<String.Index>, groups: [String])] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        let whole = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: whole).compactMap { match in
            guard let range = Range(match.range, in: text) else { return nil }
            let groups = (1..<match.numberOfRanges).map { index in Range(match.range(at: index), in: text).map { String(text[$0]) } ?? "" }
            return (range, groups)
        }
    }

    /// Returns the first date meeting the requested precision.
    static func firstDate(in dates: [FoundDate], matching precision: DatePrecision) -> String? {
        for date in dates where isGoodEnough(date, for: precision) { return String(date.value.prefix(length(for: precision))) }
        return nil
    }

    /// Returns the first suitable date following a matching label.
    static func labeledDate(using method: DateMethod, in text: String, dates: [FoundDate]) -> String? {
        guard let label = method.label else { return nil }
        var searchStart = text.startIndex
        while let found = text.range(of: label, options: [.caseInsensitive, .diacriticInsensitive], range: searchStart..<text.endIndex) {
            for date in dates where date.range.lowerBound >= found.upperBound && text.distance(from: found.upperBound, to: date.range.lowerBound) <= 40 && isGoodEnough(date, for: method.precision) {
                return String(date.value.prefix(length(for: method.precision)))
            }
            searchStart = found.upperBound
        }
        return nil
    }

    /// Indicates whether a found date satisfies a method precision.
    static func isGoodEnough(_ date: FoundDate, for precision: DatePrecision) -> Bool {
        switch precision {
        case .day: return date.precision == .day
        case .month, .year: return date.precision == .day || date.precision == .month
        case .none: return false
        }
    }

    /// Returns the output prefix length for a precision.
    static func length(for precision: DatePrecision) -> Int {
        switch precision {
        case .day: return 10
        case .month: return 7
        case .year: return 4
        case .none: return 0
        }
    }

    /// The number of days in a given month and year.
    static func daysInMonth(_ month: Int, year: Int) -> Int {
        switch month {
        case 1, 3, 5, 7, 8, 10, 12: return 31
        case 4, 6, 9, 11: return 30
        case 2: return (year % 4 == 0 && year % 100 != 0) || year % 400 == 0 ? 29 : 28
        default: return 31
        }
    }
}
