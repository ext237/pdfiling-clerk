import CoreGraphics
import Foundation

/// The parts of the scanned-page check. CLERK-014-T03.
public enum ScannedPageParts {
    /// The pixel size of the only image of `pageRef`, or nil when the page has no image or more than one.
    public static func imageSize(of pageRef: CGPDFPage) -> CGSize? {
        nil
    }

    /// True when `pageRef`, drawn small, has a pixel whose colour channels differ by more than 24.
    public static func hasColor(_ pageRef: CGPDFPage, box: CGRect) -> Bool {
        false
    }
}
