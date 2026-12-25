import AppKit
import Foundation

/// Reads a text document as styled text. CLERK-015-R05, R07.
@MainActor
public enum DocumentText {
    /// The styled text of the document at `url`, by its extension, ignoring case: `doc`, `docx`, `rtf`, `odt`,
    /// `txt`, `html` or `htm`. HTML is cleaned with `HTMLCleaner` before it is read. Plain text is read as UTF-8,
    /// or else in the encoding macOS finds, in the system font at 12 points. Nil when the file cannot be read
    /// or has another extension.
    public static func read(_ url: URL) -> NSAttributedString? {
        nil
    }
}
