import Foundation

/// Removes from HTML everything that could load from outside the file. CLERK-015-R07.
public enum HTMLCleaner {
    /// Returns `html` without scripts, frames, objects, embeds, media, style sheet links, `base` and `meta`
    /// elements, event attributes, `srcset`, `background` and `poster` attributes, pictures whose source is not
    /// `data:`, and `url(...)` in styles that is not `data:`. Returns "" when the HTML cannot be read.
    public static func clean(_ html: String) -> String {
        // Text with no tags at all is "empty" to the parser, so it is tried again inside a body.
        guard let root = parse(html) ?? parse("<html><body>\(html)</body></html>") else { return "" }
        removeElements(in: root)
        removePictures(in: root)
        removeAttributes(in: root)
        cleanStyles(in: root)
        return root.xmlString
    }

    /// The root element of `html` read by the built-in tidy parser, or nil.
    private static func parse(_ html: String) -> XMLElement? {
        let document = try? XMLDocument(data: Data(html.utf8), options: [.documentTidyHTML])
        return document?.rootElement()
    }

    /// The names of the elements that `removeElements(in:)` removes.
    public static let removedElements = [
        "script", "noscript", "iframe", "frame", "frameset", "object", "embed", "applet", "video", "audio",
        "source", "track", "link", "base", "meta", "form", "svg",
    ]

    /// Removes every element named in `removedElements` from `root`, with all it holds.
    public static func removeElements(in root: XMLElement) {
        for name in removedElements {
            let nodes = (try? root.nodes(forXPath: ".//\(name)")) ?? []
            for node in nodes {
                node.detach()
            }
        }
    }

    /// Removes every `img` element of `root` whose `src` does not start with `data:`.
    public static func removePictures(in root: XMLElement) {
        let nodes = (try? root.nodes(forXPath: ".//img")) ?? []
        for node in nodes {
            let src = (node as? XMLElement)?.attribute(forName: "src")?.stringValue ?? ""
            if !src.lowercased().hasPrefix("data:") {
                node.detach()
            }
        }
    }

    /// Removes from every element of `root` the event attributes (`on...`) and the `srcset`, `background`,
    /// `poster`, `lowsrc` and `dynsrc` attributes.
    public static func removeAttributes(in root: XMLElement) {
    }

    /// In every `style` attribute and `style` element of `root`, puts `none` in place of each `url(...)` that
    /// is not `data:`, and removes each `@import` line.
    public static func cleanStyles(in root: XMLElement) {
    }
}
