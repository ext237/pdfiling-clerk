import Foundation

/// The words and phrases of a search query. CLERK-010-R02.
public enum SearchTerms {
    /// The terms of `query`: each word, and each text in double quotes as one term, folded.
    /// Example: `Citizens "bank statement"` gives `["citizens", "bank statement"]`. Empty terms are dropped.
    public static func parse(_ query: String) -> [String] {
        fatalError("Not built yet.")
    }

    /// `text` in lower case with no accents, so that `Café` and `cafe` compare equal.
    public static func fold(_ text: String) -> String {
        fatalError("Not built yet.")
    }

    /// The FTS5 query that matches `term` as a phrase whose last word may go on: `"bank statement"*`.
    /// A double quote in the term is doubled.
    public static func ftsPhrase(_ term: String) -> String {
        fatalError("Not built yet.")
    }
}
