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
        []
    }

    /// The date that `method` finds in `text`, cut to its precision (`YYYY-MM-DD`, `YYYY-MM` or `YYYY`), or nil.
    public static func date(using method: DateMethod, in text: String) -> String? {
        nil
    }

    /// `YYYY-MM-DD` for a real date from 1900 to 2100, else nil. With `day` nil: `YYYY-MM`.
    static func value(year: Int, month: Int, day: Int?) -> String? {
        nil
    }

    /// The month number of a month name (`jan` ... `dec`, `sept`), in any case, or nil.
    static func monthNumber(_ name: String) -> Int? {
        nil
    }

    /// The dates of the number patterns (1, 2 and 6), in no set order, overlaps kept.
    static func numberDates(in text: String) -> [FoundDate] {
        []
    }

    /// The dates of the month-name patterns (3, 4 and 5), in no set order, overlaps kept.
    static func namedDates(in text: String) -> [FoundDate] {
        []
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
