import AppKit
import Foundation

/// Web archives and RTFD documents for CLERK-015-R10, R11 tests.
enum WebArchiveSample {
    static let page = URL(string: "https://shop.example/orders/1234") ?? URL(fileURLWithPath: "/")

    static let html = """
    <html><body><h1>Order 1234</h1><img src="../img/logo.png"><img src="https://shop.example/img/stamp.png">
    <img src="https://tracker.example/open.gif"><p>Total $12</p></body></html>
    """

    static var pixel: Data { Data(base64Encoded: EmailSample.pixel) ?? Data() }

    /// A resource dictionary of a web archive.
    static func resource(_ data: Data, mime: String, url: String, encoding: String? = nil) -> [String: Any] {
        var item: [String: Any] = ["WebResourceData": data, "WebResourceMIMEType": mime, "WebResourceURL": url]
        if let encoding { item["WebResourceTextEncodingName"] = encoding }
        return item
    }

    /// A binary web archive, as Safari saves it.
    static func archive(
        html: Data = Data(WebArchiveSample.html.utf8), mime: String = "text/html", encoding: String = "UTF-8"
    ) throws -> Data {
        let main = resource(html, mime: mime, url: page.absoluteString, encoding: encoding)
        let subresources = [
            resource(pixel, mime: "image/png", url: "https://shop.example/img/logo.png"),
            resource(pixel, mime: "image/png", url: "https://shop.example/img/stamp.png"),
            resource(Data("body{}".utf8), mime: "text/css", url: "https://shop.example/a.css"),
        ]
        let plist: [String: Any] = ["WebMainResource": main, "WebSubresources": subresources]
        return try PropertyListSerialization.data(fromPropertyList: plist, format: .binary, options: 0)
    }

    /// Writes an RTFD document with `text` and one picture at `url`, which becomes a folder.
    @MainActor
    static func writeRTFD(_ text: String, to url: URL) throws {
        let attachment = NSTextAttachment()
        attachment.fileWrapper = FileWrapper(regularFileWithContents: pixel)
        attachment.fileWrapper?.preferredFilename = "pixel.png"
        let styled = NSMutableAttributedString(string: text + "\n")
        styled.append(NSAttributedString(attachment: attachment))
        let wrapper = try require(styled.rtfdFileWrapper(from: NSRange(location: 0, length: styled.length)))
        try wrapper.write(to: url, options: .atomic, originalContentsURL: nil)
    }
}

/// `#require` outside a test: throws when `value` is nil.
private func require<Value>(_ value: Value?) throws -> Value {
    guard let value else { throw CocoaError(.fileReadCorruptFile) }
    return value
}
