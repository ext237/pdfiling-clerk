import Foundation

/// A Safari web archive: the saved page and the pictures saved with it. CLERK-015-R10.
public struct WebArchive: Equatable, Sendable {
    /// The HTML of the saved page.
    public let html: String
    /// The address of the saved page, against which its relative addresses are resolved.
    public let pageURL: URL?
    /// The saved pictures. The `contentID` of each is its full address.
    public let pictures: [InlinePicture]

    /// Makes a web archive.
    public init(html: String, pageURL: URL?, pictures: [InlinePicture]) {
        self.html = html
        self.pageURL = pageURL
        self.pictures = pictures
    }

    /// Reads a web archive, which is a property list (binary or XML). The page is the `WebMainResource`
    /// dictionary: its `WebResourceData` read with `MIMEDecoding.string` in its `WebResourceTextEncodingName`, and
    /// its `WebResourceURL`. Each `WebSubresources` item whose `WebResourceMIMEType` starts with `image/` is a
    /// picture whose `contentID` is its `WebResourceURL`. Nil when the data is not a web archive, or the main
    /// resource is not `text/html`.
    public static func read(_ data: Data) -> WebArchive? {
        guard let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let main = plist["WebMainResource"] as? [String: Any] else {
            return nil
        }
        
        // Check that the main resource is HTML
        guard let mimeType = main["WebResourceMIMEType"] as? String,
              mimeType.lowercased() == "text/html" else {
            return nil
        }
        
        // Get the HTML content
        guard let body = main["WebResourceData"] as? Data else {
            return nil
        }
        
        let html = MIMEDecoding.string(body, charset: main["WebResourceTextEncodingName"] as? String)
        let pageURL = (main["WebResourceURL"] as? String).flatMap { URL(string: $0) }
        
        // Extract pictures from subresources
        let items = plist["WebSubresources"] as? [[String: Any]] ?? []
        var pictures: [InlinePicture] = []
        
        for item in items {
            guard let mime = item["WebResourceMIMEType"] as? String else {
                continue
            }
            
            let lowercasedMime = mime.lowercased()
            guard lowercasedMime.starts(with: "image/") else {
                continue
            }
            
            guard let bytes = item["WebResourceData"] as? Data,
                  let url = item["WebResourceURL"] as? String else {
                continue
            }
            
            let picture = InlinePicture(contentID: url, mimeType: lowercasedMime, data: bytes)
            pictures.append(picture)
        }
        
        return WebArchive(html: html, pageURL: pageURL, pictures: pictures)
    }

    /// The page, with the `src` of each `img` element that names a saved picture (after it is resolved against
    /// `pageURL`) replaced by the picture as a `data:` address. Other sources are left as they are, for
    /// `HTMLCleaner` to remove. Returns `html` unchanged when it cannot be parsed.
    public static func inlined(_ archive: WebArchive) -> String {
        guard let document = try? XMLDocument(data: Data(archive.html.utf8), options: [.documentTidyHTML]),
              let root = document.rootElement() else {
            return archive.html
        }
        
        var saved: [String: InlinePicture] = [:]
        for picture in archive.pictures {
            saved[picture.contentID] = picture
        }
        
        let imgElements = (try? root.nodes(forXPath: ".//img")) ?? []
        let imgElementsWithCast = imgElements.compactMap { $0 as? XMLElement }
        
        for element in imgElementsWithCast {
            guard let source = element.attribute(forName: "src")?.stringValue else {
                continue
            }
            
            // Get the full address by resolving relative to pageURL
            guard let fullAddress = URL(string: source, relativeTo: archive.pageURL)?.absoluteString else {
                continue
            }
            
            // Look up the picture in our saved dictionary
            var picture = saved[fullAddress]
            if picture == nil {
                picture = saved[source]
            }
            
            // If we found a picture, replace the src attribute with data URL
            if let picture = picture {
                element.attribute(forName: "src")?.stringValue = "data:\(picture.mimeType);base64,\(picture.data.base64EncodedString())"
            }
        }
        
        return root.xmlString
    }
}
