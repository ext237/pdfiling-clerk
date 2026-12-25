import AppKit
import Foundation

/// Lays out a saved email as styled text for its PDF. CLERK-015-R06, R07.
@MainActor
public enum EmailText {
    /// The text of the email's PDF:
    /// - A header block: one line each for "From:", "To:", "Cc:" (only when not empty), "Date:" and "Subject:",
    ///   with the label in bold, then an empty line.
    /// - The body: the HTML, with each `cid:<content ID>` replaced by a `data:` address of that picture and
    ///   cleaned with `HTMLCleaner`, read as HTML; or else the plain text in the system font at 12 points.
    /// - When there are attachments: an empty line, "Attachments:" in bold, and one name on each line.
    public static func attributed(_ message: EmailMessage) -> NSAttributedString {
        NSAttributedString()
    }
}
