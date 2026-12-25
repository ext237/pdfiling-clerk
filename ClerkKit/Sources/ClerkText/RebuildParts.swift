import CoreGraphics
import CoreText
import Foundation
import ImageIO

/// The parts of the page rebuild. CLERK-014-T05.
public enum RebuildParts {
    /// `pageRef` drawn into a bitmap at `dpi`: `box.width / 72 * dpi` by `box.height / 72 * dpi` pixels,
    /// in grayscale when `gray` is true. Nil when the bitmap cannot be made.
    public static func pageImage(_ pageRef: CGPDFPage, box: CGRect, dpi: Double, gray: Bool) -> CGImage? {
        nil
    }

    /// `image` stored as a JPEG of `quality`, from 0 to 1. Nil when it cannot be made.
    public static func jpeg(_ image: CGImage, quality: Double) -> CGImage? {
        nil
    }

    /// Draws each line as invisible text at its place in `box` of `context`.
    public static func drawInvisible(_ lines: [RecognizedLine], in box: CGRect, context: CGContext) {}
}
