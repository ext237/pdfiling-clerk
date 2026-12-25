import CoreGraphics
import Foundation
import PDFKit

/// What the engine needs to know about a scanned page. CLERK-014-R03, R04.
public struct ScannedPageFacts: Equatable, Sendable {
    /// The resolution of the page image, in pixels per inch of the page: the lower of the two directions.
    public let imageDPI: Double
    /// True when the page image has colour.
    public let hasColor: Bool
    /// True when the page already has embedded text, such as a text layer that the scanner added.
    public let hasText: Bool

    /// Makes the facts.
    public init(imageDPI: Double, hasColor: Bool, hasText: Bool = false) {
        self.imageDPI = imageDPI
        self.hasColor = hasColor
        self.hasText = hasText
    }
}

/// Finds scanned pages: one image that covers the page, with or without a text layer. CLERK-014-R03.
public enum ScannedPageCheck {
    /// Returns the facts of `page` when it is a scanned page, or nil when it is not.
    public static func facts(of page: PDFPage) -> ScannedPageFacts? {
        // 1. Scanners often add a text layer, so text does not rule a page out
        let hasText = !(page.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        // 2. Get page.pageRef (a CGPDFPage). Return nil when it is nil
        guard let pageRef = page.pageRef else {
            return nil
        }

        // 3. Get image size
        guard let imageSize = ScannedPageParts.imageSize(of: pageRef) else {
            return nil
        }
        
        // 4. Get the box and handle rotation
        let box = page.bounds(for: .mediaBox)
        let (imageWidth, imageHeight) = getMatchingImageDimensions(imageSize, box: box, rotation: page.rotation)
        
        // 5. Check if image covers the page
        guard imageCoversPage(imageWidth, imageHeight, box: box) else {
            return nil
        }
        
        // 6. Check image coverage - must cover at least 90% of the page
        guard let coverage = ScannedPageParts.imageCoverage(of: pageRef, box: box), coverage >= 0.9 else {
            return nil
        }
        
        // 7. Calculate DPI
        let imageDPI = calculateImageDPI(imageWidth, imageHeight, box: box)
        
        // 8. Check if image has color
        let hasColor = ScannedPageParts.hasColor(pageRef, box: box)
        
        // 9. Return the facts
        return ScannedPageFacts(imageDPI: imageDPI, hasColor: hasColor, hasText: hasText)
    }
    
    private static func getMatchingImageDimensions(_ imageSize: CGSize, box: CGRect, rotation: Int) -> (Double, Double) {
        let imageWidth = Double(imageSize.width)
        let imageHeight = Double(imageSize.height)
        
        // When rotation is 90 or 270, the image may be drawn sideways
        if rotation == 90 || rotation == 270 {
            // Compare with swapped dimensions to see which one matches better
            let boxWidth = box.width
            let boxHeight = box.height
            
            // Calculate aspect ratios for both orientations
            let originalRatio = abs((imageWidth / imageHeight) - (boxWidth / boxHeight)) / (boxWidth / boxHeight)
            let swappedRatio = abs((imageHeight / imageWidth) - (boxHeight / boxWidth)) / (boxHeight / boxWidth)
            
            // Use the matching width and height based on which aspect ratio is closer
            if originalRatio <= swappedRatio {
                return (imageWidth, imageHeight)
            } else {
                return (imageHeight, imageWidth)
            }
        }
        
        return (imageWidth, imageHeight)
    }
    
    private static func imageCoversPage(_ imageWidth: Double, _ imageHeight: Double, box: CGRect) -> Bool {
        let boxWidth = box.width
        let boxHeight = box.height
        
        // The image covers the page when abs(imageWidth / imageHeight - boxWidth / boxHeight) / (boxWidth / boxHeight) < 0.05
        let aspectRatioDiff = abs((imageWidth / imageHeight) - (boxWidth / boxHeight)) / (boxWidth / boxHeight)
        return aspectRatioDiff < 0.05
    }
    
    private static func calculateImageDPI(_ imageWidth: Double, _ imageHeight: Double, box: CGRect) -> Double {
        let boxWidth = box.width
        let boxHeight = box.height
        
        // imageDPI = min(imageWidth / (boxWidth / 72), imageHeight / (boxHeight / 72))
        let dpi1 = imageWidth / (boxWidth / 72)
        let dpi2 = imageHeight / (boxHeight / 72)
        
        return min(dpi1, dpi2)
    }
}
