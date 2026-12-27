import CoreGraphics
import CoreText
import Foundation
import ImageIO

/// The parts of the page rebuild. CLERK-014-T05.
public enum RebuildParts {
    /// The most pixels a page is drawn with. Used by CLERK-015-T18.
    public static let maxPixels = 200_000_000

    /// `pageRef` drawn into a bitmap at `dpi`: `box.width / 72 * dpi` by `box.height / 72 * dpi` pixels,
    /// in grayscale when `gray` is true. Nil when the bitmap cannot be made or would have more than `maxPixels` pixels.
    public static func pageImage(_ pageRef: CGPDFPage, box: CGRect, dpi: Double, gray: Bool) -> CGImage? {
        let width = Int((box.width / 72 * dpi).rounded())
        let height = Int((box.height / 72 * dpi).rounded())

        guard width > 0, height > 0, width * height <= maxPixels else { return nil }

        let colorSpace = gray ? CGColorSpaceCreateDeviceGray() : CGColorSpaceCreateDeviceRGB()
        let alphaInfo = gray ? CGImageAlphaInfo.none.rawValue : CGImageAlphaInfo.noneSkipLast.rawValue

        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: colorSpace, bitmapInfo: alphaInfo) else {
            return nil
        }

        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.interpolationQuality = .high

        let scaleX = CGFloat(width) / box.width
        let scaleY = CGFloat(height) / box.height
        context.scaleBy(x: scaleX, y: scaleY)
        context.translateBy(x: -box.minX, y: -box.minY)

        context.drawPDFPage(pageRef)

        return context.makeImage()
    }

    /// `image` stored as a JPEG of `quality`, from 0 to 1. Nil when it cannot be made.
    public static func jpeg(_ image: CGImage, quality: Double) -> CGImage? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil) else {
            return nil
        }

        let options: [String: Any] = [kCGImageDestinationLossyCompressionQuality as String: quality]
        CGImageDestinationAddImage(destination, image, options as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            return nil
        }

        guard let provider = CGDataProvider(data: data as Data as CFData) else {
            return nil
        }

        return CGImage(jpegDataProviderSource: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    /// Draws each line as invisible text at its place in `box` of `context`.
    public static func drawInvisible(_ lines: [RecognizedLine], in box: CGRect, context: CGContext) {
        for line in lines {
            let place = CGRect(x: box.minX + line.box.minX * box.width, y: box.minY + line.box.minY * box.height, width: line.box.width * box.width, height: line.box.height * box.height)

            let font = CTFontCreateWithName("Helvetica" as CFString, place.height, nil)
            let attributes: [NSAttributedString.Key: Any] = [NSAttributedString.Key(kCTFontAttributeName as String): font]
            let ctLine = CTLineCreateWithAttributedString(NSAttributedString(string: line.text, attributes: attributes))

            let width = CTLineGetTypographicBounds(ctLine, nil, nil, nil)
            if width <= 0 {
                continue
            }

            context.saveGState()
            context.setTextDrawingMode(.invisible)
            context.translateBy(x: place.minX, y: place.minY + place.height * 0.2)
            context.scaleBy(x: place.width / width, y: 1)
            context.textPosition = .zero
            CTLineDraw(ctLine, context)
            context.restoreGState()
        }
    }
}
