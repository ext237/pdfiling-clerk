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
        nil
    }

    /// The page, with the `src` of each `img` element that names a saved picture (after it is resolved against
    /// `pageURL`) replaced by the picture as a `data:` address. Other sources are left as they are, for
    /// `HTMLCleaner` to remove. Returns `html` unchanged when it cannot be parsed.
    public static func inlined(_ archive: WebArchive) -> String {
        archive.html
    }
}
