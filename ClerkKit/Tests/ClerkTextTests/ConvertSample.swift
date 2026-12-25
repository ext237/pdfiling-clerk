import CoreGraphics
import Foundation
import ImageIO

/// Test files for CLERK-015: images written with ImageIO.
enum ConvertSample {
    struct WriteError: Error {}

    /// A picture of `width` by `height` pixels: a white field with a dark band at the top.
    static func picture(width: Int, height: Int) throws -> CGImage {
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
            throw WriteError()
        }
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.setFillColor(CGColor(red: 0.1, green: 0.2, blue: 0.6, alpha: 1))
        context.fill(CGRect(x: 0, y: height * 3 / 4, width: width, height: height / 4))
        guard let image = context.makeImage() else { throw WriteError() }
        return image
    }

    /// Writes `images` to `url` as one file of `type`, such as `public.jpeg`, with `orientation` (1 to 8).
    static func write(_ images: [CGImage], to url: URL, type: String, orientation: Int = 1) throws {
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, type as CFString, images.count, nil) else {
            throw WriteError()
        }
        for image in images {
            let properties: [CFString: Any] = [
                kCGImagePropertyOrientation: orientation,
                kCGImageDestinationLossyCompressionQuality: 0.9,
            ]
            CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        }
        guard CGImageDestinationFinalize(destination) else { throw WriteError() }
    }

    /// A new temporary folder.
    static func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("convert-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
