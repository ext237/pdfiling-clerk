import AppKit
import Foundation

/// Lays out styled text, with its pictures, on PDF pages. CLERK-015-R05, R06.
@MainActor
public enum AttributedPDF {
    /// Returns a PDF of `text` on pages of `paper`, with `margin` points on each side, one page after another
    /// until all the text is placed. Empty text gives one empty page.
    public static func render(_ text: NSAttributedString, paper: CGSize, margin: Double = 72) -> Data? {
        nil
    }
}
