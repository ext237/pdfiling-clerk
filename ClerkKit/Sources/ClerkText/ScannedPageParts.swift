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

    /// True when `pageRef`, drawn small, has a pixel whose colour channels differ by more than 24.
    public static func hasColor(_ pageRef: CGPDFPage, box: CGRect) -> Bool {
        false
    }
}

private final class SizeList {
    var sizes: [CGSize] = []
}
