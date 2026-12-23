import ClerkIndex
import Foundation
import PDFKit

/// Writes search tags and the app data into a staged PDF. CLERK-005-R11, R12, R13, R14, R15.
public enum PDFTagWriter {

    /// The existing keywords first, then each tag that is not there yet, ignoring case. Empty tags are dropped. CLERK-005-R12.
    public static func merge(existing: [String], tags: [String]) -> [String] {
        []
    }

    /// True when the PDF must not be changed: it is locked or encrypted, does not allow changes,
    /// or a page has a signature field. CLERK-005-R14.
    public static func isProtected(_ document: PDFDocument) -> Bool {
        true
    }

    /// Writes the keywords of the PDF at `url` merged with `tags`, and `appData` as JSON under `PDFFacts.appDataKey`.
    /// Returns true when the file was replaced. Returns false, and leaves the file as it was, when the PDF does not open,
    /// is protected, the write fails, or the written PDF has another page count. CLERK-005-R15.
    public static func write(tags: [String], appData: ClerkAppData, to url: URL) -> Bool {
        false
    }
}
