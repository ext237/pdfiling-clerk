import CoreGraphics
import Foundation

/// The parts of the scanned-page check. CLERK-014-T03.
public enum ScannedPageParts {
    /// The pixel size of the only image of `pageRef`, or nil when the page has no image or more than one.
    public static func imageSize(of pageRef: CGPDFPage) -> CGSize? {
        guard let page = pageRef.dictionary else { return nil }
        var resources: CGPDFDictionaryRef?
        guard CGPDFDictionaryGetDictionary(page, "Resources", &resources), let resources else { return nil }
        var xobjects: CGPDFDictionaryRef?
        guard CGPDFDictionaryGetDictionary(resources, "XObject", &xobjects), let xobjects else { return nil }
        let found = SizeList()
        CGPDFDictionaryApplyBlock(xobjects, { _, object, list in
            var stream: CGPDFStreamRef?
            guard CGPDFObjectGetValue(object, .stream, &stream), let stream,
                  let info = CGPDFStreamGetDictionary(stream) else { return true }
            var name: UnsafePointer<CChar>?
            guard CGPDFDictionaryGetName(info, "Subtype", &name) else { return true }
            if let name = name, String(cString: name) == "Image" {
                var width: CGPDFInteger = 0
                guard CGPDFDictionaryGetInteger(info, "Width", &width) else { return true }
                var height: CGPDFInteger = 0
                guard CGPDFDictionaryGetInteger(info, "Height", &height) else { return true }
                let size = CGSize(width: Int(width), height: Int(height))
                (list.map { Unmanaged<SizeList>.fromOpaque($0).takeUnretainedValue() }?.sizes.append(size))
            }
            return true
        }, Unmanaged.passUnretained(found).toOpaque())
        return found.sizes.count == 1 ? found.sizes[0] : nil
    }

    /// The part of `box`, from 0 to 1, that the images of `pageRef` cover where its content draws them.
    /// Nil when the page draws no image.
    public static func imageCoverage(of pageRef: CGPDFPage, box: CGRect) -> Double? {
        nil
    }

    /// True when `pageRef`, drawn small, has a pixel whose colour channels differ by more than 24.
    public static func hasColor(_ pageRef: CGPDFPage, box: CGRect) -> Bool {
        let width = 64
        let height = max(1, Int((64 * box.height / box.width).rounded()))
        
        guard let context = CGContext(data: nil,
                                      width: width,
                                      height: height,
                                      bitsPerComponent: 8,
                                      bytesPerRow: width * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
            return false
        }
        
        context.setFillColor(CGColor.white)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        
        let scaleX = CGFloat(width) / box.width
        let scaleY = CGFloat(height) / box.height
        
        context.saveGState()
        context.scaleBy(x: scaleX, y: scaleY)
        context.translateBy(x: -box.minX, y: -box.minY)
        context.drawPDFPage(pageRef)
        context.restoreGState()
        
        guard let data = context.data else {
            return false
        }
        
        let bytes = data.bindMemory(to: UInt8.self, capacity: width * height * 4)
        
        for pixelY in 0..<height {
            for pixelX in 0..<width {
                let pixelOffset = (pixelY * width + pixelX) * 4
                let red = Int(bytes[pixelOffset])
                let green = Int(bytes[pixelOffset + 1])
                let blue = Int(bytes[pixelOffset + 2])
                
                let maxChannel = max(red, green, blue)
                let minChannel = min(red, green, blue)
                
                if maxChannel - minChannel > 24 {
                    return true
                }
            }
        }
        
        return false
    }
}

private final class SizeList {
    var sizes: [CGSize] = []
}
