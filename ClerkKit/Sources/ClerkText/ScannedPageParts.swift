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
        let state = CoverageState()
        
        guard let table = CGPDFOperatorTableCreate() else { return nil }
        
        // Set up callbacks
        CGPDFOperatorTableSetCallback(table, "q") { scanner, info in
            guard let state = CoverageState.from(info) else { return }
            let last = state.stack.last ?? .identity
            state.stack.append(last)
        }
        
        CGPDFOperatorTableSetCallback(table, "Q") { scanner, info in
            guard let state = CoverageState.from(info) else { return }
            if state.stack.count > 1 {
                state.stack.removeLast()
            }
        }
        
        CGPDFOperatorTableSetCallback(table, "cm") { scanner, info in
            guard let state = CoverageState.from(info) else { return }
            var values: [CGPDFReal] = Array(repeating: 0, count: 6)
            for index in 0..<6 {
                if !CGPDFScannerPopNumber(scanner, &values[5 - index]) {
                    return
                }
            }
            let matrixA = values[0], matrixB = values[1], matrixC = values[2], matrixD = values[3], matrixE = values[4], matrixF = values[5]
            let matrix = CGAffineTransform(a: matrixA, b: matrixB, c: matrixC, d: matrixD, tx: matrixE, ty: matrixF)
            let last = state.stack.last ?? .identity
            state.stack[state.stack.count - 1] = matrix.concatenating(last)
        }
        
        CGPDFOperatorTableSetCallback(table, "Do") { scanner, info in
            guard let state = CoverageState.from(info) else { return }
            let last = state.stack.last ?? .identity
            let rect = CGRect(x: 0, y: 0, width: 1, height: 1).applying(last)
            state.drawn.append(rect)
        }
        
        let stream = CGPDFContentStreamCreateWithPage(pageRef)
        let scanner = CGPDFScannerCreate(stream, table, Unmanaged.passUnretained(state).toOpaque())
        CGPDFScannerScan(scanner)
        CGPDFScannerRelease(scanner)
        CGPDFContentStreamRelease(stream)
        CGPDFOperatorTableRelease(table)
        
        guard !state.drawn.isEmpty else { return nil }
        
        var totalArea: CGFloat = 0
        for rect in state.drawn {
            let intersection = rect.intersection(box)
            totalArea += intersection.width * intersection.height
        }
        
        let boxArea = box.width * box.height
        return Double(totalArea / boxArea)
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

private final class CoverageState {
    var stack: [CGAffineTransform] = [.identity]
    var drawn: [CGRect] = []
    static func from(_ info: UnsafeMutableRawPointer?) -> CoverageState? {
        info.map { Unmanaged<CoverageState>.fromOpaque($0).takeUnretainedValue() }
    }
}

private final class SizeList {
    var sizes: [CGSize] = []
}
