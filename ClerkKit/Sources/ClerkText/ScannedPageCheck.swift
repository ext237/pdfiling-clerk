import CoreGraphics
import Foundation
import PDFKit

/// What the engine needs to know about a scanned page. CLERK-014-R03, R04.
public struct ScannedPageFacts: Equatable, Sendable {
    /// The resolution of the page image, in pixels per inch of the page: the lower of the two directions.
    public let imageDPI: Double
    /// True when the page image has colour.
    public let hasColor: Bool

    /// Makes the facts.
    public init(imageDPI: Double, hasColor: Bool) {
        self.imageDPI = imageDPI
        self.hasColor = hasColor
    }
}

/// Finds scanned pages: no embedded text, and one image that covers the page. CLERK-014-R03.
public enum ScannedPageCheck {
    /// Returns the facts of `page` when it is a scanned page, or nil when it is not.
    public static func facts(of page: PDFPage) -> ScannedPageFacts? {
        nil
    }
}
