import AppKit
import Foundation

/// Lays out styled text, with its pictures, on PDF pages. CLERK-015-R05, R06.
@MainActor
public enum AttributedPDF {
    /// Returns a PDF of `text` on pages of `paper`, with `margin` points on each side, one page after another
    /// until all the text is placed. Empty text gives one empty page.
    public static func render(_ text: NSAttributedString, paper: CGSize, margin: Double = 72) -> Data? {
        let inner = CGSize(width: paper.width - 2 * margin, height: paper.height - 2 * margin)
        let storage = NSTextStorage(attributedString: text)
        let layout = NSLayoutManager()
        storage.addLayoutManager(layout)
        var containers: [NSTextContainer] = []

        repeat {
            let container = NSTextContainer(size: inner)
            layout.addTextContainer(container)
            containers.append(container)
            _ = layout.glyphRange(for: container)   // lays out the text that fits
        } while NSMaxRange(layout.glyphRange(for: containers[containers.count - 1])) < layout.numberOfGlyphs
            && containers.count < 2000

        let data = NSMutableData()
        var box = CGRect(origin: .zero, size: paper)
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let context = CGContext(consumer: consumer, mediaBox: &box, nil) else { return nil }

        for container in containers {
            context.beginPDFPage(nil)
            context.saveGState()
            context.translateBy(x: 0, y: paper.height)
            context.scaleBy(x: 1, y: -1)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
            let range = layout.glyphRange(for: container)
            let origin = CGPoint(x: margin, y: margin)
            layout.drawBackground(forGlyphRange: range, at: origin)
            layout.drawGlyphs(forGlyphRange: range, at: origin)
            NSGraphicsContext.restoreGraphicsState()
            context.restoreGState()
            context.endPDFPage()
        }
        context.closePDF()
        return data as Data
    }
}
