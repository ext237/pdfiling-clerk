import CoreGraphics
import CoreText
import Foundation
import ImageIO

/// Test PDFs for CLERK-014: scanned pages (one image) and text pages, on US letter paper.
enum ScanSample {
    struct WriteError: Error {}

    static let page = CGRect(x: 0, y: 0, width: 612, height: 792)

    /// An image of `lines` of black text on paper, at `dpi`. With `color`, the paper is cream and the first line red.
    static func image(dpi: Double, color: Bool, lines: [String]) throws -> CGImage {
        let width = Int(page.width / 72 * dpi), height = Int(page.height / 72 * dpi)
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
            throw WriteError()
        }
        context.setFillColor(color ? CGColor(red: 1, green: 0.95, blue: 0.8, alpha: 1) : CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let font = CTFontCreateWithName("Helvetica" as CFString, CGFloat(dpi / 72 * 18), nil)
        for (index, text) in lines.enumerated() {
            let ink = color && index == 0 ? CGColor(red: 0.8, green: 0, blue: 0, alpha: 1) : CGColor(gray: 0, alpha: 1)
            let attributes: [NSAttributedString.Key: Any] = [
                NSAttributedString.Key(kCTFontAttributeName as String): font,
                NSAttributedString.Key(kCTForegroundColorAttributeName as String): ink,
            ]
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
            context.textPosition = CGPoint(x: dpi, y: Double(height) - dpi * (1 + 0.5 * Double(index)))
            CTLineDraw(line, context)
        }
        guard let made = context.makeImage() else { throw WriteError() }
        return made
    }

    /// Writes a PDF whose pages are scans: one JPEG image (quality 0.95) drawn in `imageRect` of each page.
    static func writeScan(
        to url: URL, pages: Int = 1, dpi: Double = 300, color: Bool = true,
        lines: [String] = ["Citizens Bank", "Statement of account"], imageRect: CGRect = page,
        textLayer: String? = nil
    ) throws {
        var box = page
        guard let pdf = CGContext(url as CFURL, mediaBox: &box, nil) else { throw WriteError() }
        let jpeg = try self.jpeg(try image(dpi: dpi, color: color, lines: lines), quality: 0.95)
        for _ in 0..<pages {
            pdf.beginPDFPage(nil)
            pdf.draw(jpeg, in: imageRect)
            if let textLayer {
                let font = CTFontCreateWithName("Helvetica" as CFString, 18, nil)
                let attributes = [NSAttributedString.Key(kCTFontAttributeName as String): font]
                pdf.setTextDrawingMode(.invisible)
                pdf.textPosition = CGPoint(x: 72, y: 700)
                CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: textLayer, attributes: attributes)), pdf)
            }
            pdf.endPDFPage()
        }
        pdf.closePDF()
    }

    /// Writes a PDF with one page of embedded text.
    static func writeText(to url: URL) throws {
        var box = page
        guard let pdf = CGContext(url as CFURL, mediaBox: &box, nil) else { throw WriteError() }
        pdf.beginPDFPage(nil)
        let font = CTFontCreateWithName("Helvetica" as CFString, 14, nil)
        let attributes = [NSAttributedString.Key(kCTFontAttributeName as String): font]
        pdf.textPosition = CGPoint(x: 72, y: 700)
        CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: "Typed text", attributes: attributes)), pdf)
        pdf.endPDFPage()
        pdf.closePDF()
    }

    /// `image` as a JPEG-backed image.
    static func jpeg(_ image: CGImage, quality: Double) throws -> CGImage {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil) else {
            throw WriteError()
        }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        guard CGImageDestinationFinalize(destination), let provider = CGDataProvider(data: data),
              let made = CGImage(jpegDataProviderSource: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else {
            throw WriteError()
        }
        return made
    }

    /// A new temporary file URL.
    static func temporaryURL(_ name: String = "sample.pdf") -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("ScanSample-\(UUID().uuidString)-\(name)")
    }
}
