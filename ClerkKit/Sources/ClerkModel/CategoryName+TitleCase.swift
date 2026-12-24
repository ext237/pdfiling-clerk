import Foundation

extension CategoryName {
    /// Short words that stay lowercase inside a name.
    static let minorWords: Set<String> = ["a", "an", "and", "as", "at", "by", "for", "in", "of", "on", "or", "the", "to", "with"]

    /// `name` in Title Case: each word starts with a capital, except short joining words inside the name.
    /// A word that already has a capital letter, such as an abbreviation, stays as it is.
    public static func titleCased(_ name: String) -> String {
        let words = name.split(separator: " ", omittingEmptySubsequences: false)
        return words.enumerated().map { index, word in
            let text = String(word)
            guard text == text.lowercased(), let first = text.first else {
                return text
            }
            let inside = index > 0 && index < words.count - 1
            if inside && minorWords.contains(text) {
                return text
            }
            return first.uppercased() + text.dropFirst()
        }.joined(separator: " ")
    }
}
