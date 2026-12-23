import Foundation

/// The words and phrases of a search query. CLERK-010-R02.
public enum SearchTerms {
    /// The terms of `query`: each word, and each text in double quotes as one term, folded.
    /// Example: `Citizens "bank statement"` gives `["citizens", "bank statement"]`. Empty terms are dropped.
    public static func parse(_ query: String) -> [String] {
        var result: [String] = []
        var current = ""
        var inQuotes = false
        
        for character in query {
            if character == "\"" {
                // End current term if any
                if !current.isEmpty {
                    let trimmed = current.trimmingCharacters(in: .whitespaces)
                    if !trimmed.isEmpty {
                        result.append(fold(trimmed))
                    }
                    current = ""
                }
                inQuotes.toggle()
            } else if character.isWhitespace && !inQuotes {
                // End current term if any
                if !current.isEmpty {
                    let trimmed = current.trimmingCharacters(in: .whitespaces)
                    if !trimmed.isEmpty {
                        result.append(fold(trimmed))
                    }
                    current = ""
                }
            } else {
                // Add character to current term
                current += String(character)
            }
        }
        
        // Handle the last term if there is one
        if !current.isEmpty {
            let trimmed = current.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty {
                result.append(fold(trimmed))
            }
        }
        
        return result
    }

    /// `text` in lower case with no accents, so that `Café` and `cafe` compare equal.
    public static func fold(_ text: String) -> String {
        return text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).lowercased()
    }

    /// The FTS5 query that matches `term` as a phrase whose last word may go on: `"bank statement"*`.
    /// A double quote in the term is doubled.
    public static func ftsPhrase(_ term: String) -> String {
        return "\"" + term.replacingOccurrences(of: "\"", with: "\"\"") + "\"*"
    }
}
