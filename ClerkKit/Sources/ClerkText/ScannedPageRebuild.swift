import ClerkModel
import CoreGraphics
import Foundation
import PDFKit

/// What the rebuild of a scanned page does. CLERK-014-R04, R05.
public struct RebuildOptions: Equatable, Sendable {
    /// Draw the page again as one JPEG image at `level`.
    public let compress: Bool
    /// The dpi and quality of the new image.
    public let level: ImageLevel
    /// Make the new image grayscale, also when the page has colour.
    public let grayscale: Bool
    /// Add the OCR lines as invisible text.
    public let searchable: Bool

    /// Makes the options.
    public init(compress: Bool, level: ImageLevel, grayscale: Bool, searchable: Bool) {
        self.compress = compress
        self.level = level
        self.grayscale = grayscale
        self.searchable = searchable
    }
}

/// Draws one scanned page again: a smaller image, invisible OCR text, or both. CLERK-014-R04, R05.
public enum ScannedPageRebuild {
    /// Returns the data of a PDF with one page: `page` drawn again as `options` say. Returns nil when the page
    /// cannot be drawn.
    public static func rebuild(
        _ page: PDFPage, facts: ScannedPageFacts, options: RebuildOptions, recognizer: any PageLineRecognizer
    ) -> Data? {
        nil
    }
}
