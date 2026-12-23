import Foundation

/// Decides if the embedded text of a page is broken: fewer than half of its visible characters are letters, digits, or punctuation.
enum BrokenTextCheck {

    /// Returns true when `text` is not readable text, such as a run of symbols in place of letters.
    static func isBroken(_ text: String) -> Bool {
        let total = text.count { !($0.isWhitespace || $0.isNewline) }
        let readable = text.count { $0.isLetter || $0.isNumber || $0.isPunctuation }
        return total > 0 && readable * 2 < total
    }
}
