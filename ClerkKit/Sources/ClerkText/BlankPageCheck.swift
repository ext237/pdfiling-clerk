import CoreGraphics
import Foundation
import PDFKit

/// Decides if a page is blank: fewer than 20 dark pixels when the page is drawn at 500 pixels on its longer side.
enum BlankPageCheck {

    /// Returns true when the page has no visible content.
    static func isBlank(_ page: PDFPage) -> Bool {
        let box = page.bounds(for: .mediaBox)
        // A damaged PDF can have an empty or invalid page box. Such a page is not blank: it goes to OCR.
        guard box.width.isFinite, box.height.isFinite, box.width > 0, box.height > 0 else {
            return false
        }
        let scale = 500 / max(box.width, box.height)
        let width = max(1, Int((box.width * scale).rounded()))
        let height = max(1, Int((box.height * scale).rounded()))

        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width,
            space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else {
            return false
        }

        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.scaleBy(x: scale, y: scale)
        context.translateBy(x: -box.origin.x, y: -box.origin.y)
        page.draw(with: .mediaBox, to: context)

        guard let data = context.data else {
            return false
        }

        let pixelCount = width * height
        let bytes = Data(bytes: data, count: pixelCount)
        let darkPixels = bytes.reduce(0) { count, byte in
            count + (byte < 200 ? 1 : 0)
        }

        return darkPixels < 20
    }
}
