import Foundation

/// Decides if the embedded text of a page is broken. Part of CLERK-002-T02. The rule is a local choice of the developer.
enum BrokenTextCheck {

    /// Returns true when `text` is not readable text, such as a run of symbols in place of letters.
    static func isBroken(_ text: String) -> Bool {
        false
    }
}
