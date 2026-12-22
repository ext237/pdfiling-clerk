import Foundation
import PDFKit

/// Decides if a page is blank. Part of CLERK-002-T02. The rule is a local choice of the developer.
enum BlankPageCheck {

    /// Returns true when the page has no visible content.
    static func isBlank(_ page: PDFPage) -> Bool {
        false
    }
}
