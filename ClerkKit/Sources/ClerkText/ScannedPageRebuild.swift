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
        guard let pageRef = page.pageRef else {
            return nil
        }
        
        let box = page.bounds(for: .mediaBox)
        let data = NSMutableData()
        guard let consumer = CGDataConsumer(data: data as CFMutableData) else {
            return nil
        }
        
        var mediaBox = box
        
        guard let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            return nil
        }
        
        context.beginPDFPage(nil)
        
        // Draw the page picture
        var pageImage: CGImage?
        if !options.compress {
            context.drawPDFPage(pageRef)
        } else {
            let gray = options.grayscale || !facts.hasColor
            guard let image = RebuildParts.pageImage(pageRef, box: box, dpi: options.level.dpi, gray: gray),
                  let jpegImage = RebuildParts.jpeg(image, quality: options.level.quality) else {
                return nil
            }
            context.draw(jpegImage, in: box)
            pageImage = image
        }

        // Draw the text, read from the page image when there is one
        if options.searchable {
            guard let image = pageImage ?? RebuildParts.pageImage(pageRef, box: box, dpi: 300, gray: false) else {
                return nil
            }
            let lines = (try? recognizer.recognizeLines(in: image)) ?? []
            RebuildParts.drawInvisible(lines, in: box, context: context)
        }

        context.endPDFPage()
        context.closePDF()
        
        // Keep the page's rotation
        guard let document = PDFDocument(data: data as Data) else {
            return nil
        }
        
        document.page(at: 0)?.rotation = page.rotation
        
        return document.dataRepresentation()
    }
}
