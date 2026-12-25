import CoreGraphics
import Foundation
import PDFKit

/// Reads the embedded text of a page as lines with their places, so a redrawn page can keep it. CLERK-014-R03.
public enum PageTextLines {
    /// The lines of embedded text on `page`, with each place given as parts of `box` from 0 to 1.
    public static func lines(of page: PDFPage, box: CGRect) -> [RecognizedLine] {
        guard box.width > 0, box.height > 0, let all = page.selection(for: box) else { return [] }
        return all.selectionsByLine().compactMap { line in
            guard let text = line.string?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
                return nil
            }
            let place = line.bounds(for: page)
            guard place.width > 0, place.height > 0 else { return nil }
            let part = CGRect(
                x: (place.minX - box.minX) / box.width, y: (place.minY - box.minY) / box.height,
                width: place.width / box.width, height: place.height / box.height)
            return RecognizedLine(text: text, box: part)
        }
    }
}
