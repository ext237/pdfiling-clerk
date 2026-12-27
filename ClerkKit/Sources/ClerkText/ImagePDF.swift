import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Turns an image file into a PDF. CLERK-015-R04.
public enum ImagePDF {
    /// The longest side, in pixels, that a picture is drawn at.
    public static let maxSide = 10_000

    /// The longest side of a picture of `width` by `height` pixels as it is drawn: at most `maxSide`.
    public static func drawnSide(width: Int, height: Int) -> Int {
        min(max(width, height), maxSide)
    }

    /// Returns a PDF with one page for each image of the file at `url`: each image of a TIFF, the first image of
    /// other types. Each picture is turned upright, and each page has the picture's shape, as large as fits
    /// inside `paper` turned the way of the picture. Returns nil when the file is not an image.
    public static func make(from url: URL, paper: CGSize) -> Data? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let type = CGImageSourceGetType(source) as String?,
              CGImageSourceGetCount(source) > 0 else {
            return nil
        }

        let count = CGImageSourceGetCount(source)
        let indexes: [Int]
        if type == UTType.tiff.identifier {
            indexes = Array(0..<count)
        } else {
            indexes = [0]
        }

        let mutableData = NSMutableData()
        guard let consumer = CGDataConsumer(data: mutableData) else {
            return nil
        }

        let context = CGContext(consumer: consumer, mediaBox: nil, nil)
        guard let context = context else {
            return nil
        }

        for index in indexes {
            let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any] ?? [:]
            guard let picture = getPicture(from: source, at: index, type: type, properties: properties, url: url) else {
                return nil
            }

            // Calculate page size
            let rect = calculatePageRect(for: picture, paper: paper)

            // Add page to PDF
            var box = rect
            context.beginPage(mediaBox: &box)
            context.draw(picture, in: rect)
            context.endPage()
        }

        context.closePDF()
        return mutableData as Data
    }

    /// The picture of image `index`, upright: the file's own JPEG bytes when they need no turning.
    private static func getPicture(
        from source: CGImageSource, at index: Int, type: String, properties: [CFString: Any], url: URL
    ) -> CGImage? {
        let orientation = properties[kCGImagePropertyOrientation] as? Int ?? 1
        let width = properties[kCGImagePropertyPixelWidth] as? Int ?? 0
        let height = properties[kCGImagePropertyPixelHeight] as? Int ?? 0
        
        if type == UTType.jpeg.identifier && orientation == 1 && max(width, height) <= maxSide {
            // For JPEG with orientation 1 and within size limits, create JPEG-backed image from file bytes
            guard let provider = CGDataProvider(url: url as CFURL) else {
                return nil
            }
            return CGImage(jpegDataProviderSource: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        } else {
            // Get the upright picture using thumbnails with proper options
            let maxPixelSize = drawnSide(width: width, height: height)
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
            ]

            guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, index, options as CFDictionary) else {
                return nil
            }

            // Apply JPEG rebuild for specific formats
            if type == UTType.jpeg.identifier ||
               type == UTType.heic.identifier ||
               type == UTType.heif.identifier {
                return RebuildParts.jpeg(thumbnail, quality: 0.9)
            }

            return thumbnail
        }
    }

    /// The page of `picture`: its shape, as large as fits inside `paper` turned the way of the picture.
    private static func calculatePageRect(for picture: CGImage, paper: CGSize) -> CGRect {
        let width = Double(picture.width)
        let height = Double(picture.height)
        let long = max(paper.width, paper.height)
        let short = min(paper.width, paper.height)
        let paperWidth = width > height ? long : short
        let paperHeight = width > height ? short : long
        let scale = min(paperWidth / width, paperHeight / height)
        return CGRect(x: 0, y: 0, width: width * scale, height: height * scale)
    }
}
