import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Turns an image file into a PDF. CLERK-015-R04.
public enum ImagePDF {
    /// Returns a PDF with one page for each image of the file at `url`: each image of a TIFF, the first image of
    /// other types. Each picture is turned upright, and each page has the picture's shape, as large as fits
    /// inside `paper` turned the way of the picture. Returns nil when the file is not an image.
    public static func make(from url: URL, paper: CGSize) -> Data? {
        nil
    }
}
