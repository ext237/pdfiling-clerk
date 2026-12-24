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
    /// The dates of `text`, in text order, with no two overlapping.
    public static func find(in text: String) -> [FoundDate] {
        []
    }

    /// The date that `method` finds in `text`, cut to its precision (`YYYY-MM-DD`, `YYYY-MM` or `YYYY`), or nil.
    public static func date(using method: DateMethod, in text: String) -> String? {
        nil
    }
}
